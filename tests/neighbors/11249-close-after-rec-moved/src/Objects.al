table 77160 "NB CIA Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 77161 "NB CIA Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Seen: Boolean;

    procedure FirstTime() Result: Boolean
    begin
        Result := not Seen;
        Seen := true;
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;
}

page 77162 "NB CIA Plain"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Unsaved)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.Name := 'changed';
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(FilterWalk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.SetFilter("No.", '<>A');
                    Rec.FindFirst();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Ascend)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.SetAscending("No.", false);
                    Rec.FindFirst();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Deleted)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.Delete();
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Renamed)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.Rename('Z');
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(NoClose)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(CloseError)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Error('after %1', Rec."No.");
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Twice)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Rec.Next(-1);
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;
}

page 77163 "NB CIA Veto"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('Q ' + Rec."No.");
        exit(false);
    end;
}

page 77164 "NB CIA Find"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

page 77165 "NB CIA Ext"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;
}

page 77166 "NB CIA Subscribed"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;
}

page 77167 "NB CIA Card"
{
    PageType = Card;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;
}

page 77168 "NB CIA Part"
{
    PageType = ListPart;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;
}

page 77169 "NB CIA Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB CIA Part") { ApplicationArea = All; }
        }
    }
}

pageextension 77170 "NB CIA Ext Extension" extends "NB CIA Ext"
{
    layout
    {
        modify(NameF) { Visible = true; }
    }
}

codeunit 77171 "NB CIA Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB CIA Subscribed", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen()
    begin
    end;
}

page 77187 "NB CIA Save"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    CurrPage.SaveRecord();
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Unsaved)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.Name := 'changed';
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(FilterWalk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.SetFilter("No.", '<>A');
                    Rec.FindFirst();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Ascend)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.SetAscending("No.", false);
                    Rec.FindFirst();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Deleted)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.Delete();
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Renamed)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.Rename('Z');
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(NoClose)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(CloseError)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Error('after %1', Rec."No.");
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
            action(Twice)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Rec.Next(-1);
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;
}

page 77188 "NB CIA QueryError"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('Q ' + Rec."No.");
        Error('query close');
    end;
}

page 77190 "NB CIA ErrorOnce"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CloseOnly)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No.");
                end;
            }
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('Q ' + Rec."No.");
        if Log.FirstTime() then
            Error('query close');
        exit(true);
    end;
}

page 77191 "NB CIA Gone"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WalkDrop)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Rec.Delete();
                    Log.Add('F ' + Rec."No.");
                end;
            }
            action(DropMarked)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                    No: Code[10];
                begin
                    No := Rec."No.";
                    Rec.FindLast();
                    Rec.Mark(true);
                    Rec.Get(No);
                    CurrPage.Close();
                    Rec.MarkedOnly(true);
                    Rec.Delete();
                    Log.Add('F ' + Rec."No.");
                end;
            }
            action(Drop)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    CurrPage.Close();
                    Rec.Delete();
                    Log.Add('F ' + Rec."No.");
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;
}

page 77195 "NB CIA ErrorNoRead"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('Q ' + Rec."No.");
        if Log.FirstTime() then
            Error('query close');
        exit(true);
    end;
}

page 77199 "NB CIA Both"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FilterDrop)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.SetRange("No.", 'A');
                    Rec.FindFirst();
                    CurrPage.Close();
                    Rec.Delete();
                    Log.Add('F ' + Rec."No.");
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('C ' + Rec."No.");
    end;
}

page 77200 "NB CIA BothClose"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FilterDrop)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.SetRange("No.", Rec."No.");
                    CurrPage.Close();
                    Rec.Delete();
                    Log.Add('F ' + Rec."No.");
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('C ' + Rec."No.");
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('P ' + Rec."No.");
    end;
}

page 77201 "NB CIA CloseFails"
{
    PageType = List;
    SourceTable = "NB CIA Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CloseOnly)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No.");
                end;
            }
            action(Walk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB CIA Log";
                begin
                    Rec.FindLast();
                    CurrPage.Close();
                    Log.Add('E ' + Rec."No." + '.' + Rec.Name + ' x=' + xRec."No." + '.' + xRec.Name);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('R ' + Rec."No." + '.' + Rec.Name);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB CIA Log";
    begin
        Log.Add('Q ' + Rec."No.");
        if Log.FirstTime() then
            Error('query close');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Error('close page');
    end;
}
