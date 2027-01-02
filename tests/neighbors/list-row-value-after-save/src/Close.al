// A test that comes back to a saved row and closes the page: code that runs at the close sees the row. And an action that
// inserts a row on a list sorted by the edited field.
page 70660 "LRC Ext List"
{
    PageType = List;
    SourceTable = "LRU Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

pageextension 70661 "LRC Ext" extends "LRC Ext List"
{
    trigger OnClosePage()
    var
        Log: Codeunit "LRU Log";
    begin
        Log.Add('close ' + Rec.Value);
    end;
}

page 70665 "LRC Query Ext List"
{
    PageType = List;
    SourceTable = "LRU Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

pageextension 70666 "LRC Query Ext" extends "LRC Query Ext List"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "LRU Log";
    begin
        Log.Add('ext query ' + Rec.Value);
        exit(true);
    end;
}

page 70667 "LRC Query List"
{
    PageType = List;
    SourceTable = "LRU Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "LRU Log";
    begin
        Log.Add('query ' + Rec.Value);
        exit(true);
    end;
}

page 70662 "LRC Bind List"
{
    PageType = List;
    SourceTable = "LRU Row";
    SourceTableView = sorting(Value, "No.");
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AddRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "LRU Row";
                begin
                    Row."No." := 'BB';
                    Row.Insert(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

codeunit 70663 "LRC Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"LRC Bind List", OnClosePageEvent, '', false, false)]
    local procedure Closed(var Rec: Record "LRU Row")
    var
        Log: Codeunit "LRU Log";
    begin
        Log.Add('event ' + Rec.Value);
    end;
}

page 70668 "LRC Key Quiet"
{
    PageType = List;
    SourceTable = "LRU Row";
    SourceTableView = sorting(Value, "No.");
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 70669 "LRC Key Read"
{
    PageType = List;
    SourceTable = "LRU Row";
    SourceTableView = sorting(Value, "No.");
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

codeunit 70664 "LRC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        Row: Record "LRU Row";
        Log: Codeunit "LRU Log";
        No: Text;
    begin
        Row.DeleteAll();
        foreach No in 'A,B,C'.Split(',') do begin
            Row."No." := CopyStr(No, 1, 10);
            Row.Insert(false);
        end;
        Log.Take();
    end;

    local procedure Equal(Expected: Text; Shown: Text)
    begin
        if Expected <> Shown then
            Error('expected %1, shown %2', Expected, Shown);
    end;

    [Test]
    procedure ComeBackAndClose_ExtensionClosePage_SeesTheRow()
    var
        Log: Codeunit "LRU Log";
        Rows: TestPage "LRC Ext List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Log.Take();
        Rows.Close();
        Equal('close new;', Log.Take());
    end;

    [Test]
    procedure ComeBackAndClose_ExtensionQueryClosePage_SeesTheRow()
    var
        Log: Codeunit "LRU Log";
        Rows: TestPage "LRC Query Ext List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Log.Take();
        Rows.Close();
        Equal('ext query new;', Log.Take());
    end;

    [Test]
    procedure ComeBackAndClose_QueryClosePage_SeesTheRow()
    var
        Log: Codeunit "LRU Log";
        Rows: TestPage "LRC Query List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Log.Take();
        Rows.Close();
        Equal('query new;', Log.Take());
    end;

    [Test]
    procedure ComeBackAndClose_SubscriberBoundAfterTheMove_SeesTheRow()
    var
        Log: Codeunit "LRU Log";
        Subscriber: Codeunit "LRC Subscriber";
        Rows: TestPage "LRC Bind List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Log.Take();
        BindSubscription(Subscriber);
        Rows.Close();
        Equal('event new;', Log.Take());
    end;

    [Test]
    procedure ComeBackAndClose_NoCode_StoredRow()
    var
        Row: Record "LRU Row";
        Rows: TestPage "LRC Bind List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Rows.Close();
        Row.Get('A');
        Equal('new', Row.Value);
    end;

    [Test]
    procedure OtherKey_ActionInsertsARow_GoToRecord()
    var
        Row: Record "LRU Row";
        Rows: TestPage "LRC Bind List";
        Found: Boolean;
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Rows.AddRow.Invoke();
        Row.Get('BB');
        Found := Rows.GoToRecord(Row);
        Equal('Yes BB 3', Format(Found) + ' ' + Rows."No.".Value() + ' ' + Rows."Same Value".Value());
    end;

    [Test]
    procedure OtherKey_Quiet_NoteEdited_ActionOnTheNextRow_Previous()
    var
        Rows: TestPage "LRC Key Quiet";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Note.SetValue('new');
        Rows.Next();
        Rows.Nothing.Invoke();
        Rows.Previous();
        Equal('B modified ', Rows."No.".Value() + ' ' + Rows.Note.Value());
    end;

    [Test]
    procedure OtherKey_Read_NoteEdited_ActionOnTheNextRow_Previous()
    var
        Rows: TestPage "LRC Key Read";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Note.SetValue('new');
        Rows.Next();
        Rows.Nothing.Invoke();
        Rows.Previous();
        Equal('B modified ', Rows."No.".Value() + ' ' + Rows.Note.Value());
    end;
}
