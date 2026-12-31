table 80000 "NB PR Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Item; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByItem; Item) { }
    }

    procedure Touch()
    begin
    end;

    procedure Mark_()
    begin
        Rec.Item := 'SEEN';
    end;
}

codeunit 80001 "NB PR Log"
{
    SingleInstance = true;

    var
        T: Text;

    procedure Clear()
    begin
        T := '';
    end;

    procedure Add(S: Text)
    begin
        T += S;
    end;

    procedure Get(): Text
    begin
        exit(T);
    end;
}

codeunit 80002 "NB PR Calc"
{
    var
        Log: Codeunit "NB PR Log";

    procedure Init()
    begin
    end;

    procedure InitFor(No: Integer)
    begin
    end;

    procedure ByValue(Row: Record "NB PR Row" temporary)
    begin
        Log.Add('R' + Row."No." + ';');
    end;

    procedure Modifies(Row: Record "NB PR Row" temporary)
    begin
        Row.Item := 'SEEN';
        Row.Modify();
    end;

    procedure Deletes(Row: Record "NB PR Row" temporary)
    begin
        Row.Delete();
    end;

    procedure PassesOn(Row: Record "NB PR Row" temporary)
    begin
        ByVar(Row);
    end;

    procedure RunsProc(Row: Record "NB PR Row" temporary)
    begin
        Row.Touch();
    end;

    procedure AsVariant(Row: Variant)
    begin
    end;

    procedure NonTemporary(Row: Record "NB PR Row")
    begin
        Log.Add('R' + Row."No." + ';');
    end;

    procedure ByVar(var Row: Record "NB PR Row" temporary)
    begin
        Log.Add('R' + Row."No." + ';');
    end;
}

page 80010 "NB PR Rows45"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80050 "NB PR Rows45"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR Rows45";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80011 "NB PR Rows21"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 21 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80051 "NB PR Rows21"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR Rows21";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80012 "NB PR Rows5"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80052 "NB PR Rows5"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR Rows5";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 2 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80013 "NB PR Sorted"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.");
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80053 "NB PR Sorted"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR Sorted";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80014 "NB PR NoAfterGet"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80054 "NB PR NoAfterGet"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR NoAfterGet";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80015 "NB PR EditableYes"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = true;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80055 "NB PR EditableYes"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR EditableYes";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80016 "NB PR Database"
{
    PageType = List;
    SourceTable = "NB PR Row";
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80056 "NB PR Database"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR Database";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80017 "NB PR Edit"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80057 "NB PR Edit"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR Edit";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenEdit();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80018 "NB PR HeaderValue"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { field(Head; Shown) { } repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
        Shown := Rec."No.";
    end;

    var
        Log: Codeunit "NB PR Log";
        Shown: Text;
}

codeunit 80058 "NB PR HeaderValue"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR HeaderValue";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 19 do
            P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        P.Previous();
        T += '|last previous ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80019 "NB PR KeyThenNext"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 45 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80059 "NB PR KeyThenNext"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR KeyThenNext";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        P.GoToKey('O144');
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80020 "NB PR KeyLastHeld"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 21 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            Rec.Insert();
        end;
        Rec.Get('O101');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80060 "NB PR KeyLastHeld"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR KeyLastHeld";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        P.GoToKey('O120');
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}
