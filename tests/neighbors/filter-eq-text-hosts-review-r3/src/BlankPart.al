// Review 3 of al-runner pull request 12071: which fields of the blank record a FactBox reads without a row hold a filter value.
// The blank record follows the cells measured on a local BC of the 28 series, minor 5 (a standalone app, cell names shape_field_source
// such as FB_K_VC; corpus PR 2919 receives them). OUT to TWO ran at a GoToKey and a Next, SUBVIEW and GROUP1 too since review 5.
// DROP0 and KEEP0 show the filter group 0 rule of review 5.

table 50100 "PB Host Line"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

codeunit 50100 "PB Log"
{
    SingleInstance = true;

    var
        Buf: Text;

    procedure Add(T: Text)
    begin
        Buf += T;
    end;

    procedure Take() Result: Text
    begin
        Result := Buf;
        Buf := '';
    end;
}

table 50101 "PB Part Line"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Group No."; Integer) { }
        field(3; Kind; Integer) { }
        field(4; Sub; Integer) { }
        field(5; Other; Text[10]) { InitValue = 'init'; }
    }
    keys { key(PK; "Entry No.") { } }
}

table 50102 "PB Sub Line"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Group No."; Integer) { }
        field(3; Kind; Integer) { }
        field(4; Sub; Integer) { }
        field(5; Other; Text[10]) { InitValue = 'init'; }
    }
    keys { key(PK; "Entry No.", Sub) { } }
}

page 50110 "PB Part OUT"
{
    PageType = CardPart;
    SourceTable = "PB Part Line";
    
    

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;
}

page 50130 "PB Host OUT"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part OUT") { SubPageLink = "Group No." = field(Id), Kind = const(7); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50111 "PB Part ALL"
{
    PageType = CardPart;
    SourceTable = "PB Part Line";
    PopulateAllFields = true;
    

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;
}

page 50131 "PB Host ALL"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part ALL") { SubPageLink = "Group No." = field(Id), Kind = const(7); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50112 "PB Part VIEW"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";
    
    SourceTableView = where(Sub = const(5), Kind = const(7));

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;
}

page 50132 "PB Host VIEW"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part VIEW") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50113 "PB Part VIEWALL"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";
    PopulateAllFields = true;
    SourceTableView = where(Sub = const(5), Kind = const(7));

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;
}

page 50133 "PB Host VIEWALL"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part VIEWALL") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50114 "PB Part OPEN"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";
    
    

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;

    trigger OnOpenPage()
    begin
        Rec.SetRange(Sub, 5);
        Rec.SetRange(Kind, 7);
    end;
}

page 50134 "PB Host OPEN"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part OPEN") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50115 "PB Part TEMP"
{
    PageType = CardPart;
    SourceTable = "PB Part Line";
    SourceTableTemporary = true;
    

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;

    trigger OnOpenPage()
    begin
        Add(1);
        Add(3);
    end;

    local procedure Add(No: Integer)
    begin
        Rec.Init();
        Rec."Entry No." := No;
        Rec."Group No." := No;
        Rec.Kind := 7;
        Rec.Other := 'row';
        Rec.Insert();
    end;
}

page 50135 "PB Host TEMP"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part TEMP") { SubPageLink = "Entry No." = field(Id), Kind = const(7); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50116 "PB Part TWO"
{
    PageType = CardPart;
    SourceTable = "PB Part Line";
    
    

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;
}

page 50136 "PB Host TWO"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part TWO") { SubPageLink = "Entry No." = field(Id), "Group No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50117 "PB Part SUBVIEW"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";
    
    

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;
}

page 50137 "PB Host SUBVIEW"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part SUBVIEW") { SubPageLink = "Entry No." = field(Id); SubPageView = where(Sub = const(5)); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50118 "PB Part GROUP1"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";
    
    

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(1);
        Rec.SetRange(Sub, 5);
        Rec.FilterGroup(0);
    end;
}

page 50138 "PB Host GROUP1"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R) { field(IdF; Rec.Id) { } }
        }
        area(FactBoxes) { part(Info; "PB Part GROUP1") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50119 "PB Part DROP0"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;

    trigger OnOpenPage()
    begin
        Rec.SetRange(Sub, 9);
    end;
}

page 50139 "PB Host DROP0"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "PB Part DROP0") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

page 50120 "PB Part KEEP0"
{
    PageType = CardPart;
    SourceTable = "PB Sub Line";

    layout { area(Content) { field(EntryF; Rec."Entry No.") { } } }

    var
        L: Codeunit "PB Log";

    trigger OnAfterGetCurrRecord()
    begin
        L.Add(StrSubstNo('P:e=%1 g=%2 k=%3 s=%4 o=%5;', Rec."Entry No.", Rec."Group No.", Rec.Kind, Rec.Sub, Rec.Other));
    end;

    trigger OnOpenPage()
    begin
        Rec.SetRange("Entry No.", 3);
    end;
}

page 50140 "PB Host KEEP0"
{
    PageType = Worksheet;
    SourceTable = "PB Host Line";
    SourceTableTemporary = true;
    InsertAllowed = false;

    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { part(Info; "PB Part KEEP0") { SubPageLink = "Entry No." = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var
                    I: Integer;
                begin
                    for I := 1 to 3 do begin
                        Rec.Id := I;
                        Rec.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

codeunit 50101 "PB Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PB Log";

    local procedure Check(Ran: Text; Expected: Text)
    begin
        if Ran <> Expected then
            Error('ran %1, expected %2', Ran, Expected);
    end;

    local procedure Store(No: Integer)
    var
        Line: Record "PB Part Line";
    begin
        Line."Entry No." := No;
        Line."Group No." := No;
        Line.Kind := 7;
        Line.Other := 'row';
        if Line.Insert() then;
    end;

    local procedure StoreSub(No: Integer)
    var
        Line: Record "PB Sub Line";
    begin
        Line."Entry No." := No;
        Line."Group No." := No;
        Line.Kind := 7;
        Line.Sub := 5;
        Line.Other := 'row';
        if Line.Insert() then;
    end;

    [Test]
    procedure OUT_GoToKey()
    var
        P: TestPage "PB Host OUT";
        Opened: Text;
    begin
        Store(1);
        Store(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Opened := Log.Take();
        P.GoToKey(3);
        Check(Opened, 'P:e=0 g=0 k=0 s=0 o=init;P:e=1 g=1 k=7 s=0 o=row;');
        Check(Log.Take(), 'P:e=0 g=0 k=0 s=0 o=init;P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure OUT_Next()
    var
        P: TestPage "PB Host OUT";
        To2: Text;
    begin
        Store(1);
        Store(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        To2 := Log.Take();
        P.Next();
        Check(To2, 'P:e=0 g=0 k=0 s=0 o=init;');
        Check(Log.Take(), 'P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure ALL_GoToKey()
    var
        P: TestPage "PB Host ALL";
        Opened: Text;
    begin
        Store(1);
        Store(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Opened := Log.Take();
        P.GoToKey(3);
        Check(Opened, 'P:e=0 g=0 k=0 s=0 o=init;P:e=1 g=1 k=7 s=0 o=row;');
        Check(Log.Take(), 'P:e=0 g=2 k=7 s=0 o=init;P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure ALL_Next()
    var
        P: TestPage "PB Host ALL";
        To2: Text;
    begin
        Store(1);
        Store(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        To2 := Log.Take();
        P.Next();
        Check(To2, 'P:e=0 g=2 k=7 s=0 o=init;');
        Check(Log.Take(), 'P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure VIEW_GoToKey()
    var
        P: TestPage "PB Host VIEW";
        Opened: Text;
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Opened := Log.Take();
        P.GoToKey(3);
        Check(Opened, 'P:e=0 g=0 k=0 s=5 o=init;P:e=1 g=1 k=7 s=5 o=row;');
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=5 o=init;P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure VIEW_Next()
    var
        P: TestPage "PB Host VIEW";
        To2: Text;
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        To2 := Log.Take();
        P.Next();
        Check(To2, 'P:e=2 g=0 k=0 s=5 o=init;');
        Check(Log.Take(), 'P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure VIEWALL_GoToKey()
    var
        P: TestPage "PB Host VIEWALL";
        Opened: Text;
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Opened := Log.Take();
        P.GoToKey(3);
        Check(Opened, 'P:e=0 g=0 k=7 s=5 o=init;P:e=1 g=1 k=7 s=5 o=row;');
        Check(Log.Take(), 'P:e=2 g=0 k=7 s=5 o=init;P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure VIEWALL_Next()
    var
        P: TestPage "PB Host VIEWALL";
        To2: Text;
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        To2 := Log.Take();
        P.Next();
        Check(To2, 'P:e=2 g=0 k=7 s=5 o=init;');
        Check(Log.Take(), 'P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure OPEN_GoToKey()
    var
        P: TestPage "PB Host OPEN";
        Opened: Text;
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Opened := Log.Take();
        P.GoToKey(3);
        Check(Opened, 'P:e=0 g=0 k=0 s=0 o=init;P:e=1 g=1 k=7 s=5 o=row;');
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=0 o=init;P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure OPEN_Next()
    var
        P: TestPage "PB Host OPEN";
        To2: Text;
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        To2 := Log.Take();
        P.Next();
        Check(To2, 'P:e=2 g=0 k=0 s=0 o=init;');
        Check(Log.Take(), 'P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure TEMP_GoToKey()
    var
        P: TestPage "PB Host TEMP";
        Opened: Text;
    begin
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Opened := Log.Take();
        P.GoToKey(3);
        Check(Opened, 'P:e=0 g=0 k=0 s=0 o=init;P:e=1 g=1 k=7 s=0 o=row;');
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=0 o=init;P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure TEMP_Next()
    var
        P: TestPage "PB Host TEMP";
        To2: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        To2 := Log.Take();
        P.Next();
        Check(To2, 'P:e=2 g=0 k=0 s=0 o=init;');
        Check(Log.Take(), 'P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure TWO_GoToKey()
    var
        P: TestPage "PB Host TWO";
        Opened: Text;
    begin
        Store(1);
        Store(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Opened := Log.Take();
        P.GoToKey(3);
        Check(Opened, 'P:e=0 g=0 k=0 s=0 o=init;P:e=1 g=1 k=7 s=0 o=row;');
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=0 o=init;P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure TWO_Next()
    var
        P: TestPage "PB Host TWO";
        To2: Text;
    begin
        Store(1);
        Store(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        To2 := Log.Take();
        P.Next();
        Check(To2, 'P:e=2 g=0 k=0 s=0 o=init;');
        Check(Log.Take(), 'P:e=3 g=3 k=7 s=0 o=row;');
    end;

    [Test]
    procedure SUBVIEW_GoToKey()
    var
        P: TestPage "PB Host SUBVIEW";
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        // BC cell FB_K_PC: the SubPageView value stands on the blank record.
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=5 o=init;P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure SUBVIEW_Next()
    var
        P: TestPage "PB Host SUBVIEW";
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        // BC cell FB_K_PC.
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=5 o=init;');
    end;

    [Test]
    procedure GROUP1_GoToKey()
    var
        P: TestPage "PB Host GROUP1";
    begin
        StoreSub(1);
        StoreSub(3);
        Log.Take();
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        // BC cell FB_K_S00_SR_1: the filter of group 1 names the value on the blank record.
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=5 o=init;P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure GROUP1_Next()
    var
        P: TestPage "PB Host GROUP1";
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        // BC cell FB_K_S00_SR_1.
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=5 o=init;');
    end;

    // A group 0 filter of OnOpenPage that no row of the part's table matches is dropped: the part shows the row under its link.
    // BC cells FB_K_VC_OTHER_0, FB_K_LC_OTHER_0, FB_K_LF_SAMEF_0.
    [Test]
    procedure DROP0_GoToKey()
    var
        P: TestPage "PB Host DROP0";
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=0 o=init;P:e=3 g=3 k=7 s=5 o=row;');
    end;

    // A group 0 filter that another row matches stays, so the row under the link stays hidden. No BC cell hides it this way.
    [Test]
    procedure KEEP0_GoToKey()
    var
        P: TestPage "PB Host KEEP0";
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.GoToKey(3);
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=0 o=init;P:e=3 g=3 k=7 s=5 o=row;');
    end;

    [Test]
    procedure KEEP0_Next()
    var
        P: TestPage "PB Host KEEP0";
    begin
        StoreSub(1);
        StoreSub(3);
        P.OpenEdit();
        P.Fill.Invoke();
        Log.Take();
        P.Next();
        Check(Log.Take(), 'P:e=2 g=0 k=0 s=0 o=init;');
    end;
}
