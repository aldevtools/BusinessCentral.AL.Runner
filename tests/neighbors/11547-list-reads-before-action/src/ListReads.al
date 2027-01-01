table 77300 "NB LR Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

page 77318 "NB LR MoveLastFail"
{
    PageType = List;
    SourceTable = "NB LR Row";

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
            action(Peek)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.FindLast();
                    Error('stop');
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

codeunit 77301 "NB LR Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Add(Entry: Text)
    begin
        Text += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Text;
        Text := '';
    end;
}

table 77320 "NB LR Qty Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// A header filter with CurrPage.Update leaves these pages to filter_new_line.rs: they read as on main.
page 77319 "NB LR Header"
{
    PageType = List;
    SourceTable = "NB LR Qty Row";
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(QtyFilter; QtyFilter)
                {
                    trigger OnValidate()
                    begin
                        CurrentQty := QtyFilter;
                        Rec.SetRange(Qty, CurrentQty);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(QtyF; Rec.Qty) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Qty, CurrentQty);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    var
        Log: Codeunit "NB LR Log";
        QtyFilter: Integer;
        CurrentQty: Integer;
}

page 77302 "NB LR Plain"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    
                end;
            }
            action(Assign)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.Name := 'u';
                end;
            }
            action(UpdateFalse)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    CurrPage.Update(false);
                end;
            }
            action(UpdateTrue)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.Name := 'u';
                    CurrPage.Update(true);
                end;
            }
            action(SaveRec)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.Name := 'u';
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77303 "NB LR Temp"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnOpenPage()
    var
        Row: Record "NB LR Row";
    begin
        if Row.FindSet() then
            repeat
                Rec := Row;
                Rec.Insert();
            until Row.Next() = 0;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77304 "NB LR View"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;
    SourceTableView = sorting(Name) order(descending);

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77305 "NB LR Update"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77306 "NB LR Delete"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.Delete();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77307 "NB LR Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB LR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77308 "NB LR Both"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 77309 "NB LR Filtering"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoF; Rec."No.") { }
                field(NameF; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.SetFilter("No.", '<>%1', 'B');
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77310 "NB LR Keyed"
{
    PageType = List;
    SourceTable = "NB LR Row";
    ApplicationArea = All;

    layout { area(Content) { repeater(Rows) { field(NoF; Rec."No.") { } field(NameF; Rec.Name) { } } } }

    actions
    {
        area(Processing)
        {
            action(Peek)
            {
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                end;
            }
            action(Jump)
            {
                trigger OnAction()
                begin
                    Log.Add('J' + Rec."No.");
                    Rec.FindLast();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77311 "NB LR Extended"
{
    PageType = List;
    SourceTable = "NB LR Row";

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
            action(Peek)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

pageextension 77312 "NB LR Extension" extends "NB LR Extended"
{
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB LR Log";
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 77313 "NB LR Desc"
{
    PageType = List;
    SourceTable = "NB LR Row";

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
            action(Peek)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnOpenPage()
    begin
        Rec.Ascending(false);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77314 "NB LR Modifying"
{
    PageType = List;
    SourceTable = "NB LR Row";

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
            action(Peek)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.Name := 'q';
                    Rec.Modify();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77315 "NB LR BothDelete"
{
    PageType = List;
    SourceTable = "NB LR Row";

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
            action(Peek)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.Delete();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77316 "NB LR MoveFail"
{
    PageType = List;
    SourceTable = "NB LR Row";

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
            action(Peek)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.FindFirst();
                    Error('stop');
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

page 77317 "NB LR Assigning"
{
    PageType = List;
    SourceTable = "NB LR Row";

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
            action(Peek)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('E' + Rec."No.");
                    Rec.Name := 'm';
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB LR Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;
}

codeunit 77340 "NB LR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure HeaderFilterClose()
    var
        P: TestPage "NB LR Header";
        Log: Codeunit "NB LR Log";
    begin
        SeedQty();
        P.OpenEdit();
        Log.Take();
        P.QtyFilter.SetValue(4);
        Log.Add('/');
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure HeaderFilterAction()
    var
        P: TestPage "NB LR Header";
        Log: Codeunit "NB LR Log";
    begin
        SeedQty();
        P.OpenEdit();
        Log.Take();
        P.QtyFilter.SetValue(4);
        Log.Add('/');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure HeaderFilterNextAction()
    var
        P: TestPage "NB LR Header";
        Log: Codeunit "NB LR Log";
    begin
        SeedQty();
        P.OpenEdit();
        Log.Take();
        P.QtyFilter.SetValue(4);
        Log.Add('/');
        P.Next();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure HeaderFilterLastClose()
    var
        P: TestPage "NB LR Header";
        Log: Codeunit "NB LR Log";
    begin
        SeedQty();
        P.OpenEdit();
        Log.Take();
        P.QtyFilter.SetValue(4);
        Log.Add('/');
        P.Last();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure HeaderFilterFirstNextClose()
    var
        P: TestPage "NB LR Header";
        Log: Codeunit "NB LR Log";
    begin
        SeedQty();
        P.OpenEdit();
        Log.Take();
        P.QtyFilter.SetValue(4);
        Log.Add('/');
        P.First();
        P.Next();
        P.Close();
        Error(Log.Take());
    end;

    local procedure SeedQty()
    var
        Row: Record "NB LR Qty Row";
    begin
        Row.DeleteAll();
        InsertQty('A');
        InsertQty('B');
        InsertQty('C');
        Commit();
    end;

    local procedure InsertQty(No: Code[10])
    var
        Row: Record "NB LR Qty Row";
    begin
        Row."No." := No;
        Row.Qty := 4;
        Row.Insert();
    end;

    local procedure Seed(Count: Integer)
    var
        Row: Record "NB LR Row";
        Log: Codeunit "NB LR Log";
        i: Integer;
        No: Text[1];
    begin
        Row.DeleteAll();
        for i := 1 to Count do begin
            No[1] := 64 + i;
            Row."No." := No;
            No[1] := 123 - i;
            Row.Name := No;
            Row.Insert();
        end;
        Commit();
        Log.Take();
    end;

    [Test]
    procedure LastThenClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastPreviousAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Previous();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastFirstAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.First();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastSetValueAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.NameF.SetValue('z');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure NextTwiceAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Next();
        P.Next();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortThenLast()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortAndBack()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.Ascending(false);
        P.Filter.Ascending(true);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure FilterThenAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("No.", '<>B');
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortThenFilter()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Filter.SetFilter("No.", '<>B');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Rows1_Action()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(1);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Rows1_SortAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(1);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Filter.Ascending(false);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Rows2_Action()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(2);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Rows2_SortAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(2);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Filter.Ascending(false);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Rows25_Action()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(25);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Rows25_SortAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(25);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Filter.Ascending(false);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Temp_Action()
    var
        P: TestPage "NB LR Temp";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Temp_LastAction()
    var
        P: TestPage "NB LR Temp";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure View_Action()
    var
        P: TestPage "NB LR View";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure View_LastAction()
    var
        P: TestPage "NB LR View";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Update_Action()
    var
        P: TestPage "NB LR Update";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Update_LastAction()
    var
        P: TestPage "NB LR Update";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Delete_Action()
    var
        P: TestPage "NB LR Delete";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Delete_LastAction()
    var
        P: TestPage "NB LR Delete";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Worksheet_Action()
    var
        P: TestPage "NB LR Worksheet";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Worksheet_LastAction()
    var
        P: TestPage "NB LR Worksheet";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Filtering_Action()
    var
        P: TestPage "NB LR Filtering";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Filtering_LastAction()
    var
        P: TestPage "NB LR Filtering";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Both_Action()
    var
        P: TestPage "NB LR Both";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Both_LastAction()
    var
        P: TestPage "NB LR Both";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure View_AscendingAction()
    var
        P: TestPage "NB LR View";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.Ascending(true);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Both_SortLast()
    var
        P: TestPage "NB LR Both";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure Plain_OpenView()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure AscendingNoChange()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.Ascending(true);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortFirstLast()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.First();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastThenSort()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Filter.Ascending(false);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure BothSortNext()
    var
        P: TestPage "NB LR Both";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Next();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure BothSortGoTo()
    var
        P: TestPage "NB LR Both";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.GoToKey('A');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortedJump()
    var
        P: TestPage "NB LR Keyed";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Jump.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastJumpAction()
    var
        P: TestPage "NB LR Keyed";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Jump.Invoke();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure NextThenSort()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Next();
        P.Filter.SetCurrentKey(Name);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortThenFirst()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.First();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure ActionThenSort()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Filter.SetCurrentKey(Name);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortThenBackToKey()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Filter.SetCurrentKey("No.");
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure ExtendedPageAction()
    var
        P: TestPage "NB LR Extended";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure DescByPageCodeAction()
    var
        P: TestPage "NB LR Desc";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure ModifyingActionFirstRow()
    var
        P: TestPage "NB LR Modifying";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure BothSortDelete()
    var
        P: TestPage "NB LR BothDelete";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortActionSort()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Peek.Invoke();
        P.Filter.Ascending(false);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastModifyClose()
    var
        P: TestPage "NB LR Modifying";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastMoveFailClose()
    var
        P: TestPage "NB LR MoveFail";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        asserterror P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure LastMoveFailPeek()
    var
        P: TestPage "NB LR MoveFail";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Last();
        asserterror P.Peek.Invoke();
        asserterror P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure ActionModifyLastClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
        Row: Record "NB LR Row";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Peek.Invoke();
        Row.Get('B');
        Row.Name := 'q';
        Row.Modify();
        P.Last();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure DescendingTwice()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.Ascending(false);
        P.Filter.Ascending(false);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackThenAction()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure SortedAssigningAction()
    var
        P: TestPage "NB LR Assigning";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure AscendingAfterWrite()
    var
        Row: Record "NB LR Row";
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Row.Get('A');
        Row.Name := 'z';
        Row.Modify();
        Log.Take();
        P.Filter.Ascending(true);
        Error(Log.Take() + P.NameF.Value());
    end;

    [Test]
    procedure GoToBackFailClose()
    var
        P: TestPage "NB LR MoveFail";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        asserterror P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackModifyClose()
    var
        P: TestPage "NB LR Modifying";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackWriteClose()
    var
        Row: Record "NB LR Row";
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        Row.Get('A');
        Row.Name := 'q';
        Row.Modify();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackWriteOtherClose()
    var
        Row: Record "NB LR Row";
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        Row.Get('C');
        Row.Name := 'q';
        Row.Modify();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackDeleteClose()
    var
        P: TestPage "NB LR Delete";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackInsertClose()
    var
        Row: Record "NB LR Row";
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        Row."No." := 'D';
        Row.Insert();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackMovedRecClose()
    var
        P: TestPage "NB LR MoveLastFail";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        asserterror P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackRenameClose()
    var
        Row: Record "NB LR Row";
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        Row.Get('B');
        Row.Rename('D');
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackTwoRowsClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(2);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('B');
        P.GoToKey('A');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackFourRowsClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(4);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackAssignClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.Assign.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackUpdateFalseClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.UpdateFalse.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackUpdateTrueClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.UpdateTrue.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackSaveRecordClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        Log.Take();
        P.GoToKey('C');
        P.GoToKey('A');
        P.SaveRec.Invoke();
        P.Close();
        Error(Log.Take());
    end;

    [Test]
    procedure GoToBackSortedClose()
    var
        P: TestPage "NB LR Plain";
        Log: Codeunit "NB LR Log";
    begin
        Seed(3);
        P.OpenEdit();
        P.Filter.SetCurrentKey(Name);
        P.GoToKey('A');
        Log.Take();
        P.GoToKey('B');
        P.GoToKey('A');
        P.Peek.Invoke();
        P.Close();
        Error(Log.Take());
    end;
}
