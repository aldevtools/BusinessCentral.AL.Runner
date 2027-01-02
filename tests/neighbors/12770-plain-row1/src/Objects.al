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

page 80021 "NB PR WalkThenKey"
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

codeunit 80061 "NB PR WalkThenKey"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR WalkThenKey";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 20 do
            P.Next();
        Log.Clear();
        P.GoToKey('O140');
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80022 "NB PR ActionGet"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Rec.Get('O120');
                end;
            }
        }
    }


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

codeunit 80062 "NB PR ActionGet"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR ActionGet";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        P.Act.Invoke();
        P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80023 "NB PR ActionDesc"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Rec.Ascending(false);
                end;
            }
        }
    }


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

codeunit 80063 "NB PR ActionDesc"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR ActionDesc";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        P.Act.Invoke();
        P.Previous();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80024 "NB PR FindActionGet"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                    Rec.Get('O120');
                end;
            }
        }
    }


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

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80064 "NB PR FindActionGet"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR FindActionGet";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        P.Act.Invoke();
        P.Next();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80025 "NB PR FindKeyThenNext"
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

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80065 "NB PR FindKeyThenNext"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR FindKeyThenNext";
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

page 80026 "NB PR FindWalkThenKey"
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

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB PR Log";
}

codeunit 80066 "NB PR FindWalkThenKey"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR FindWalkThenKey";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 20 do
            P.Next();
        Log.Clear();
        P.GoToKey('O140');
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Next();
        T += '|next ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80027 "NB PR Asserted"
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

codeunit 80067 "NB PR Asserted"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR Asserted";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        P."No.".AssertEquals('O101');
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

page 80028 "NB PR WalkThenAction"
{
    PageType = List;
    SourceTable = "NB PR Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }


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

codeunit 80068 "NB PR WalkThenAction"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB PR Log";
        P: TestPage "NB PR WalkThenAction";
        T: Text;
        I: Integer;
    begin
        Log.Clear();
        P.OpenView();
        for I := 1 to 20 do
            P.Next();
        Log.Clear();
        P.Act.Invoke();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Last();
        T += '|last '  + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}
