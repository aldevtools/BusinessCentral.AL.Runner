table 79900 "NB TO Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    procedure Touch()
    begin
    end;
}

codeunit 79901 "NB TO Log"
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

page 79902 "NB TO Plain"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79960 "NB TO Plain"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Plain";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79903 "NB TO Find"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79961 "NB TO Find"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Find";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79904 "NB TO PlainRow2"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(2);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79962 "NB TO PlainRow2"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO PlainRow2";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79905 "NB TO PlainRow1"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(1);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79963 "NB TO PlainRow1"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO PlainRow1";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79906 "NB TO FindRow1"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(1);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79964 "NB TO FindRow1"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO FindRow1";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79907 "NB TO PlainLast"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(30);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79965 "NB TO PlainLast"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO PlainLast";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79908 "NB TO FindFive"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 5 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(3);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79966 "NB TO FindFive"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO FindFive";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79909 "NB TO PlainMiddle"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 60 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(30);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79967 "NB TO PlainMiddle"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO PlainMiddle";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79910 "NB TO Editable"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79968 "NB TO Editable"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Editable";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79911 "NB TO OpenEdit"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79969 "NB TO OpenEdit"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO OpenEdit";
        T: Text;
    begin
        Log.Clear();
        P.OpenEdit();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79912 "NB TO Viewed"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;
    SourceTableView = sorting("No.");

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79970 "NB TO Viewed"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Viewed";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79913 "NB TO Curr"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C;');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79971 "NB TO Curr"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Curr";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79914 "NB TO NextRec"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79972 "NB TO NextRec"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO NextRec";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79915 "NB TO Filtered"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
        Rec.SetRange(Kind, 'YES');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79973 "NB TO Filtered"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Filtered";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79916 "NB TO Descending"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
        Rec.Ascending(false);
        Rec.FindFirst();
        Rec.Next(10);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79974 "NB TO Descending"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Descending";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79917 "NB TO Stored"
{
    PageType = List;
    SourceTable = "NB TO Row";
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79975 "NB TO Stored"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Stored";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79918 "NB TO SetsRec"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
        Rec.Kind := 'SEEN';
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79976 "NB TO SetsRec"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO SetsRec";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79919 "NB TO Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79977 "NB TO Worksheet"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Worksheet";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79920 "NB TO Card"
{
    PageType = ListPlus;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79978 "NB TO Card"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Card";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79921 "NB TO NoAgr"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;


    var
        Log: Codeunit "NB TO Log";
}

codeunit 79979 "NB TO NoAgr"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO NoAgr";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79922 "NB TO Extended"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

pageextension 79950 "NB TO Ext" extends "NB TO Extended"
{
}

codeunit 79980 "NB TO Extended"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Extended";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79923 "NB TO Subscribed"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79951 "NB TO Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB TO Subscribed", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure Seen(var Rec: Record "NB TO Row")
    begin
    end;
}

codeunit 79981 "NB TO Subscribed"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO Subscribed";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79924 "NB TO LastAfter"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(5);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79982 "NB TO LastAfter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO LastAfter";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|Last=' + Format(P.Last()) + ':');
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79925 "NB TO NextAfter"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79983 "NB TO NextAfter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO NextAfter";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|Next=' + Format(P.Next()) + ':');
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79926 "NB TO PrevAfter"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79984 "NB TO PrevAfter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO PrevAfter";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|Previous=' + Format(P.Previous()) + ':');
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

table 79901 "NB TO Temp Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79927 "NB TO BranchOnWhich"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(1);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which = '=>' then begin
            Log.Add('B;');
            exit(false);
        end;
        exit(Rec.Find(Which));
    end;
    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79985 "NB TO BranchOnWhich"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO BranchOnWhich";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79928 "NB TO TempTable"
{
    PageType = List;
    SourceTable = "NB TO Temp Row";
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79986 "NB TO TempTable"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO TempTable";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}

page 79929 "NB TO RecProc"
{
    PageType = List;
    SourceTable = "NB TO Row";
    SourceTableTemporary = true;
    Editable = false;

    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            if No mod 2 = 1 then
                Rec.Kind := 'YES'
            else
                Rec.Kind := 'NO';
            Rec.Insert();
        end;
        Rec.Get(25);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Rec.Touch();
        exit(Rec.Find(Which));
    end;
    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."No.") + ';');
    end;

    var
        Log: Codeunit "NB TO Log";
}

codeunit 79987 "NB TO RecProc"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Log: Codeunit "NB TO Log";
        P: TestPage "NB TO RecProc";
        T: Text;
    begin
        Log.Clear();
        P.OpenView();
        T := 'on ' + P."No.".Value() + ': ' + Log.Get();
        Log.Clear();
        Log.Add('|First=' + Format(P.First()) + ':' + P."No.".Value());
        Error('%1 %2', T, Log.Get());
    end;
}
