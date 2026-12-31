table 80000 "NB TV Row"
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

codeunit 80001 "NB TV Log"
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

codeunit 80002 "NB TV Calc"
{
    var
        Log: Codeunit "NB TV Log";

    procedure Init()
    begin
    end;

    procedure InitFor(No: Integer)
    begin
    end;

    procedure ByValue(Row: Record "NB TV Row" temporary)
    begin
        Log.Add('R' + Row."No." + ';');
    end;

    procedure Modifies(Row: Record "NB TV Row" temporary)
    begin
        Row.Item := 'SEEN';
        Row.Modify();
    end;

    procedure Deletes(Row: Record "NB TV Row" temporary)
    begin
        Row.Delete();
    end;

    procedure PassesOn(Row: Record "NB TV Row" temporary)
    begin
        ByVar(Row);
    end;

    procedure RunsProc(Row: Record "NB TV Row" temporary)
    begin
        Row.Touch();
    end;

    procedure AsVariant(Row: Variant)
    begin
    end;

    procedure NonTemporary(Row: Record "NB TV Row")
    begin
        Log.Add('R' + Row."No." + ';');
    end;

    procedure ByVar(var Row: Record "NB TV Row" temporary)
    begin
        Log.Add('R' + Row."No." + ';');
    end;
}

page 80010 "NB TV Sorted"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.");
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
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
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80050 "NB TV Sorted"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Sorted";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80011 "NB TV ByValue"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.ByValue(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80051 "NB TV ByValue"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV ByValue";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80012 "NB TV SortedByValue"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.");
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.ByValue(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80052 "NB TV SortedByValue"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV SortedByValue";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80013 "NB TV ByVar"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.ByVar(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80053 "NB TV ByVar"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV ByVar";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80014 "NB TV Where"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.") where(Item = filter(<> ''));
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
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
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80054 "NB TV Where"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Where";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80015 "NB TV Descending"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.") order(descending);
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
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
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80055 "NB TV Descending"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Descending";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80016 "NB TV OtherKey"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Item);
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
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
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80056 "NB TV OtherKey"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV OtherKey";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80017 "NB TV Foreign"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.");
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Calc.Init();
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80057 "NB TV Foreign"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Foreign";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80018 "NB TV TableProc"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.");
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Rec.Touch();
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80058 "NB TV TableProc"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV TableProc";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80019 "NB TV NoFind"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.");
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80059 "NB TV NoFind"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV NoFind";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80020 "NB TV Writes"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
        Rec.Mark_();
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
        Held: Record "NB TV Row" temporary;
        RecRef: RecordRef;
}

codeunit 80070 "NB TV Writes"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Writes";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80021 "NB TV Reads"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
        Rec.Touch();
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
        Held: Record "NB TV Row" temporary;
        RecRef: RecordRef;
}

codeunit 80071 "NB TV Reads"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Reads";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80022 "NB TV RecRef"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
        RecRef.GetTable(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
        Held: Record "NB TV Row" temporary;
        RecRef: RecordRef;
}

codeunit 80072 "NB TV RecRef"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV RecRef";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80023 "NB TV Copied"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
        Held.Copy(Rec, true);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
        Held: Record "NB TV Row" temporary;
        RecRef: RecordRef;
}

codeunit 80073 "NB TV Copied"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Copied";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80024 "NB TV Assigned"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
        Held := Rec;
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
        Held: Record "NB TV Row" temporary;
        RecRef: RecordRef;
}

codeunit 80074 "NB TV Assigned"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Assigned";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80025 "NB TV ForeignArg"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.");
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Calc.InitFor(1);
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80075 "NB TV ForeignArg"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV ForeignArg";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80026 "NB TV ViewOtherKey"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Item);
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
        Rec.SetCurrentKey("No.");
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
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80076 "NB TV ViewOtherKey"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV ViewOtherKey";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80027 "NB TV Modifies"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.Modifies(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80077 "NB TV Modifies"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Modifies";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80028 "NB TV Deletes"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.Deletes(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80078 "NB TV Deletes"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV Deletes";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80029 "NB TV PassesOn"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.PassesOn(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80079 "NB TV PassesOn"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV PassesOn";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80030 "NB TV RunsProc"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.RunsProc(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80080 "NB TV RunsProc"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV RunsProc";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80031 "NB TV AsVariant"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.AsVariant(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80081 "NB TV AsVariant"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV AsVariant";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80032 "NB TV NonTemp"
{
    PageType = List;
    SourceTable = "NB TV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Item; Rec.Item) { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := 'O' + Format(100 + No);
            if No in [2, 4] then
                Rec.Item := 'BIKE'
            else
                Rec.Item := 'CART';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Calc.NonTemporary(Rec);
    end;

    var
        Calc: Codeunit "NB TV Calc";
        Log: Codeunit "NB TV Log";
}

codeunit 80082 "NB TV NonTemp"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Row: Record "NB TV Row" temporary;
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV NonTemp";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        P.Filter.SetFilter(Item, 'BIKE');
        T += '|filter ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Row."No." := 'O104';
        Row.Item := 'BIKE';
        T += '|goto ' + Format(P.GoToRecord(Row)) + ' ' + P."No.".Value() + ': ' + Log.Get();
        Error('%1', T);
    end;
}

page 80033 "NB TV RowOne"
{
    PageType = List;
    SourceTable = "NB TV Row";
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

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No." + ';');
    end;

    var
        Log: Codeunit "NB TV Log";
}

codeunit 80083 "NB TV RowOne"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV RowOne";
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
        Error('%1', T);
    end;
}

page 80034 "NB TV PlainRowOne"
{
    PageType = List;
    SourceTable = "NB TV Row";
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
        Log: Codeunit "NB TV Log";
}

codeunit 80084 "NB TV PlainRowOne"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TV Log";
        P: TestPage "NB TV PlainRowOne";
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
        Error('%1', T);
    end;
}
