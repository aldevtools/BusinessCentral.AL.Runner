// Cells of corpus PR 3000 "APH Host Trigger Save Tests": a page with OnModifyRecord opened with OpenView, and a temporary source.
table 55250 "Neutral Mx Row"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Description; Text[50]) { }
        field(3; Saves; Integer) { }
        field(4; Linked; Code[10])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Neutral Mx Line".Linked where(Code = field(Code)));
        }
    }

    keys { key(PK; Code) { Clustered = true; } }

    trigger OnModify()
    begin
        Saves += 1;
    end;
}

table 55251 "Neutral Mx Line"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Linked; Code[10]) { }
    }

    keys { key(PK; Code) { Clustered = true; } }
}

table 55252 "Neutral Mx Temp"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Description; Text[50]) { }
    }

    keys { key(PK; Code) { Clustered = true; } }

    trigger OnModify()
    var
        Written: Record "Neutral Mx Written";
    begin
        Written.Code := Description;
        Written.Insert();
    end;
}

table 55253 "Neutral Mx Written"
{
    fields
    {
        field(1; Code; Code[50]) { }
    }

    keys { key(PK; Code) { Clustered = true; } }
}

page 55254 "Neutral Mx Lines"
{
    PageType = ListPart;
    SourceTable = "Neutral Mx Line";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Code; Rec.Code) { } }
        }
    }
}

page 55255 "Neutral Mx Guard Current"
{
    PageType = Document;
    SourceTable = "Neutral Mx Row";

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Description; Rec.Description) { }
            part(Lines; "Neutral Mx Lines") { SubPageLink = Code = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Rec.CalcFields(Linked); end; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    begin
    end;
}

page 55256 "Neutral Mx Guard Record"
{
    PageType = Document;
    SourceTable = "Neutral Mx Row";

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Description; Rec.Description) { }
            part(Lines; "Neutral Mx Lines") { SubPageLink = Code = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Rec.CalcFields(Linked); end; }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    begin
    end;
}

page 55257 "Neutral Mx Guard Both"
{
    PageType = Document;
    SourceTable = "Neutral Mx Row";

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Description; Rec.Description) { }
            part(Lines; "Neutral Mx Lines") { SubPageLink = Code = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Rec.CalcFields(Linked); end; }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    begin
    end;
}

page 55258 "Neutral Mx Guard Find"
{
    PageType = Document;
    SourceTable = "Neutral Mx Row";

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Description; Rec.Description) { }
            part(Lines; "Neutral Mx Lines") { SubPageLink = Code = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calculate) { trigger OnAction() begin Rec.CalcFields(Linked); end; }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnModifyRecord(): Boolean
    begin
    end;
}

page 55259 "Neutral Mx Temp Current"
{
    PageType = Document;
    SourceTable = "Neutral Mx Temp";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Description; Rec.Description) { }
            part(Lines; "Neutral Mx Lines") { SubPageLink = Code = field(Code); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Idle) { trigger OnAction() begin end; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Code := 'T1';
        Rec.Insert();
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 55260 "Neutral Mx Temp Solo"
{
    PageType = Document;
    SourceTable = "Neutral Mx Temp";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Description; Rec.Description) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Idle) { trigger OnAction() begin end; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Code := 'T1';
        Rec.Insert();
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 55261 "Neutral Mx Temp Guard Solo"
{
    PageType = Document;
    SourceTable = "Neutral Mx Temp";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
            field(Description; Rec.Description) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Idle) { trigger OnAction() begin end; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Code := 'T1';
        Rec.Insert();
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    begin
    end;
}

codeunit 55262 "Neutral Matrix Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Current_OnModifyRecord_View_Calculate()
    var
        Row: Record "Neutral Mx Row";
        Card: TestPage "Neutral Mx Guard Current";
    begin
        Seed(Row);
        Card.OpenView();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.Close();
        CheckNotSaved();
    end;

    [Test]
    procedure Record_OnModifyRecord_View_Calculate()
    var
        Row: Record "Neutral Mx Row";
        Card: TestPage "Neutral Mx Guard Record";
    begin
        Seed(Row);
        Card.OpenView();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.Close();
        CheckNotSaved();
    end;

    [Test]
    procedure Both_OnModifyRecord_View_Calculate()
    var
        Row: Record "Neutral Mx Row";
        Card: TestPage "Neutral Mx Guard Both";
    begin
        Seed(Row);
        Card.OpenView();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.Close();
        CheckNotSaved();
    end;

    [Test]
    procedure Find_OnModifyRecord_View_Calculate()
    var
        Row: Record "Neutral Mx Row";
        Card: TestPage "Neutral Mx Guard Find";
    begin
        Seed(Row);
        Card.OpenView();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.Close();
        CheckNotSaved();
    end;

    [Test]
    procedure Temporary_Current_Typed()
    var
        Card: TestPage "Neutral Mx Temp Current";
    begin
        Clear();
        Card.OpenEdit();
        Card.Description.SetValue('typed');
        Card.Idle.Invoke();
        CheckWritten();
        Card.Close();
    end;

    [Test]
    procedure Temporary_Solo_Typed()
    var
        Card: TestPage "Neutral Mx Temp Solo";
    begin
        Clear();
        Card.OpenEdit();
        Card.Description.SetValue('typed');
        Card.Idle.Invoke();
        CheckWritten();
        Card.Close();
    end;

    [Test]
    procedure Temporary_GuardSolo_Typed()
    var
        Card: TestPage "Neutral Mx Temp Guard Solo";
    begin
        Clear();
        Card.OpenEdit();
        Card.Description.SetValue('typed');
        Card.Idle.Invoke();
        CheckWritten();
        Card.Close();
    end;

    local procedure Seed(var Row: Record "Neutral Mx Row")
    var
        Line: Record "Neutral Mx Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        Row.Code := 'A1';
        Row.Description := 'Original';
        Row.Insert();
        Line.Code := 'A1';
        Line.Linked := 'L';
        Line.Insert();
        Commit();
    end;

    local procedure Clear()
    var
        Written: Record "Neutral Mx Written";
    begin
        Written.DeleteAll();
        Commit();
    end;

    local procedure CheckNotSaved()
    var
        Row: Record "Neutral Mx Row";
    begin
        Row.Get('A1');
        if Row.Saves <> 0 then
            Error('the page saved the row, saves=%1', Row.Saves);
    end;

    local procedure CheckWritten()
    var
        Written: Record "Neutral Mx Written";
    begin
        if not Written.Get('typed') then
            Error('the temporary row was not saved before the action');
    end;
}
