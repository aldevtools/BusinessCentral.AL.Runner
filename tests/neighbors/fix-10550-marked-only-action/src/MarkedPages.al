codeunit 75879 "MOA Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        Total: Integer;
        Preset: Text;
        Mode: Text;
        Armed: Boolean;
        Done: Boolean;

    procedure Reset(NewTotal: Integer; NewPreset: Text; NewMode: Text)
    begin
        Trace := '';
        Total := NewTotal;
        Preset := NewPreset;
        Mode := NewMode;
        Armed := false;
        Done := false;
    end;

    procedure Add(EventText: Text)
    begin
        if Trace <> '' then
            Trace += ' ';
        Trace += EventText;
    end;

    procedure Get(): Text
    begin
        exit(Trace);
    end;

    procedure Rows(): Integer
    begin
        exit(Total);
    end;

    procedure PresetMarks(): Text
    begin
        exit(Preset);
    end;

    procedure Arm(On: Boolean)
    begin
        Armed := On;
    end;

    // A row callback after the action: reads, unmarks the row once, or narrows the filter once.
    procedure Callback(var R: Record Integer)
    begin
        if (not Armed) or Done then
            exit;
        if Mode = 'mark' then begin
            Done := true;
            R.Mark(false);
            Add('unmark' + Format(R.Number));
        end;
        if Mode = 'filter' then begin
            Done := true;
            R.SetRange(Number, 1, 2);
            Add('filter');
        end;
    end;
}

table 75904 "MOA Int"
{
    fields
    {
        field(1; No; Integer) { }
        field(2; Alt; Integer) { }
    }
    keys
    {
        key(PK; No) { Clustered = true; }
        key(K2; Alt) { }
    }
}

table 75905 "MOA Code"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; No; Integer) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

page 75906 "MOA Part"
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
                field(Number; Rec.Number) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 2 do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "MOA Log";
    begin
        Log.Add('part' + Format(Rec.Number));
    end;
}
page 75907 "MOA P0"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75908 "MOA P1"
{
    PageType = List;
    SourceTable = "MOA Int";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.No) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.No) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75909 "MOA P2"
{
    PageType = List;
    SourceTable = "MOA Code";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Code)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get('C' + Format(1000 + i));
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.No) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.No) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75910 "MOA P3"
{
    PageType = List;
    SourceTable = "MOA Int";
    SourceTableView = sorting(Alt);
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.No) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.No) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75911 "MOA P4"
{
    PageType = List;
    SourceTable = "MOA Int";
    SourceTableView = sorting(No) order(descending);
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.No) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.No) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75912 "MOA P5"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    Editable = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75913 "MOA P6"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75914 "MOA P7"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    Editable = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75916 "MOA P8"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75917 "MOA P9"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    DeleteAllowed = false;
    Editable = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75918 "MOA P10"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75919 "MOA P11"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    Editable = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75923 "MOA P12"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75944 "MOA P13"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

pageextension 75946 "MOA P13 Ext" extends "MOA P13"
{
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "MOA Log";
    begin
        Log.Add('extagr' + Format(Rec.Number));
        Log.Callback(Rec);
    end;
}

page 75947 "MOA P14"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

pageextension 75948 "MOA P14 Ext" extends "MOA P14"
{
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "MOA Log";
    begin
        Log.Add('extagr' + Format(Rec.Number));
        Log.Callback(Rec);
    end;
}

page 75949 "MOA P15"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

codeunit 75950 "MOA P15 Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"MOA P15", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnAGR(var Rec: Record Integer)
    var
        Log: Codeunit "MOA Log";
    begin
        Log.Add('subagr' + Format(Rec.Number));
        Log.Callback(Rec);
    end;
}

page 75955 "MOA P16"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

codeunit 75956 "MOA P16 Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"MOA P16", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnAGR(var Rec: Record Integer)
    var
        Log: Codeunit "MOA Log";
    begin
        Log.Add('subagr' + Format(Rec.Number));
        Log.Callback(Rec);
    end;
}

page 75958 "MOA P17"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr' + Format(Rec.Number));
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75959 "MOA P18"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr' + Format(Rec.Number));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

page 75964 "MOA P19"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
            part(Hidden; "MOA Part")
            {
                ApplicationArea = All;
                Visible = false;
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
                    Toggle();
                end;
            }
            action(ShowUpdF)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update(false);
                end;
            }
            action(ShowUpdT)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Toggle();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        for i := 1 to Log.Rows() do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
        Log.Callback(Rec);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    local procedure Toggle()
    begin
        ShowMarkedOnly := not ShowMarkedOnly;
        Rec.MarkedOnly(ShowMarkedOnly);
        Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
        Log.Arm(ShowMarkedOnly);
    end;

    // What the caller of the page variable sees after the call.
    procedure Caller(): Text
    var
        T: Text;
    begin
        T := 'cur=' + Format(Rec.Number) + ' curmark=' + Format(Rec.Mark(), 0, 2) + ' mo=' + Format(Rec.MarkedOnly(), 0, 2) + ' count=' + Format(Rec.Count()) + ' rows=';
        if Rec.FindSet() then
            repeat
                T += Format(Rec.Number) + ';';
            until Rec.Next() = 0;
        exit(T);
    end;

    var
        Log: Codeunit "MOA Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
}

