// The shapes of corpus "LRU Again Tests" with the values of BC 28.5: page code, a page action, a second edit and long lists on a row a move saved.
table 70621 "LRU Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Value; Text[20]) { }
        field(3; Note; Text[40]) { }
        field(4; "Same Value"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("LRU Row" where(Value = field(Value)));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    begin
        Note := 'modified ' + Value;
    end;
}

codeunit 70622 "LRU Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

page 70623 "LRU List"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('read ' + Rec."No." + ' ' + Rec.Value);
    end;

    var
        Log: Codeunit "LRU Log";
}

page 70630 "LRU Again List"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('validate ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('action ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('modify ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
        exit(true);
    end;

    var
        Log: Codeunit "LRU Log";
        Shown: Text;
}

page 70631 "LRU Again Plain"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('validate ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('action ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('modify ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
        exit(true);
    end;

    var
        Log: Codeunit "LRU Log";
}

page 70632 "LRU Again Find"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('action ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    var
        Log: Codeunit "LRU Log";
        Shown: Text;
}

page 70633 "LRU Again Temp"
{
    PageType = List;
    SourceTable = "LRU Row";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Row: Record "LRU Row";
    begin
        if Row.FindSet() then
            repeat
                Rec := Row;
                Rec.Insert(false);
            until Row.Next() = 0;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    var
        Shown: Text;
}

page 70634 "LRU Again ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LRU Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    var
        Shown: Text;
}

page 70635 "LRU Again FindNext"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    var
        Shown: Text;
}

page 70636 "LRU Again Key"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('action ' + Rec.Value + ',' + Rec.Note + '~' + xRec.Value + ',' + xRec.Note);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    var
        Log: Codeunit "LRU Log";
        Shown: Text;
}

page 70637 "LRU Again Desc"
{
    PageType = List;
    SourceTable = "LRU Row";
    SourceTableView = sorting("No.") order(descending);
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    var
        Shown: Text;
}

page 70638 "LRU Again Delayed"
{
    PageType = List;
    SourceTable = "LRU Row";
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    var
        Shown: Text;
}

page 70639 "LRU Again NoInsert"
{
    PageType = List;
    SourceTable = "LRU Row";
    InsertAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    var
        Shown: Text;
}

page 70640 "LRU Again ExtBase"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
            }
        }
    }
}

page 70641 "LRU Again ModOwn"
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
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Rec.Modify(true);
        exit(false);
    end;

    var
        Shown: Text;
}

page 70642 "LRU Again Card"
{
    PageType = Card;
    SourceTable = "LRU Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field("Same Value"; Rec."Same Value") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Shown := 'read ' + Rec.Value;
    end;

    var
        Shown: Text;
}

pageextension 70643 "LRU Again Ext" extends "LRU Again ExtBase"
{
    trigger OnAfterGetRecord()
    begin
        Reads += 1;
    end;

    var
        Reads: Integer;
}

codeunit 70644 "LRU Again Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "LRU Observer";
        Log: Codeunit "LRU Log";

    local procedure Initialize()
    var
        Row: Record "LRU Row";
    begin
        Row.DeleteAll();
        AddRow('A');
        AddRow('B');
        AddRow('C');
        Log.Take();
    end;

    local procedure AddRow(No: Code[10])
    var
        Row: Record "LRU Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Insert(false);
    end;

    local procedure AddRows(Total: Integer)
    var
        I: Integer;
    begin
        for I := 4 to Total do
            AddRow(RowNo(I));
    end;

    local procedure RowNo(I: Integer): Code[10]
    begin
        if I <= 3 then
            exit(CopyStr('ABC', I, 1));
        exit(CopyStr('C' + Format(1000 + I), 1, 10));
    end;

    local procedure ChangeRow(No: Code[10])
    var
        Row: Record "LRU Row";
    begin
        Row.Get(No);
        Row.Value := 'other';
        Row.Note := 'by test code';
        Row.Modify(false);
    end;

    local procedure StoredRow(No: Code[10]): Text
    var
        Row: Record "LRU Row";
    begin
        Row.Get(No);
        exit(Row.Value + '|' + Row.Note);
    end;

    [Test]
    procedure SavedRow_List_SecondEdit_RecAndXRec()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('second');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate second,modified new~new,modified new;');
        Observer.Expect('save', 'modify second,modified new~new,modified new;');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_FirstValueTypedAgain_RecAndXRec()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate ,modified new~new,modified new;');
        Observer.Expect('save', 'modify ,modified new~new,modified new;');
        Observer.Expect('stored', '|modified ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_Action_RecAndXRec()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Look.Invoke();
        Observer.Observe('action', Log.Take());
        Observer.Observe('after the action', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Rows.Next();
        Observer.Observe('back again', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('code when coming back', '');
        Observer.Expect('action', 'action new,modified new~new,modified new;');
        Observer.Expect('after the action', 'B|new|modified new|1|read new');
        Observer.Expect('back again', 'B|new|modified new|1|read new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_ChangedByTestCode_SecondEdit_RecAndXRec()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('second');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate second,modified new~new,modified new;');
        Observer.Expect('save', 'modify second,modified new~new,modified new;');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_ChangedByTestCode_FirstValueTypedAgain_RecAndXRec()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate ,modified new~new,modified new;');
        Observer.Expect('save', 'modify ,modified new~new,modified new;');
        Observer.Expect('stored', '|modified ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_ChangedByTestCode_Action_RecAndXRec()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Look.Invoke();
        Observer.Observe('action', Log.Take());
        Observer.Observe('after the action', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Rows.Next();
        Observer.Observe('back again', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('code when coming back', '');
        Observer.Expect('action', 'action new,modified new~new,modified new;');
        Observer.Expect('after the action', 'B|other|by test code|1|read other');
        Observer.Expect('back again', 'B|other|by test code|1|read other');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_ActionOnAnotherRow_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Rows.Look.Invoke();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('back', 'B|other|by test code|1|read other');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_GoToKey_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.GoToKey('C');
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.GoToKey('B');
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_SecondEdit_RecAndXRec()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('second');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate second,modified new~new,modified new;');
        Observer.Expect('save', 'modify second,modified new~new,modified new;');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_FirstValueTypedAgain_RecAndXRec()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate ,modified new~new,modified new;');
        Observer.Expect('save', 'modify ,modified new~new,modified new;');
        Observer.Expect('stored', '|modified ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_Action_RecAndXRec()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Look.Invoke();
        Observer.Observe('action', Log.Take());
        Observer.Observe('after the action', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Previous();
        Rows.Next();
        Observer.Observe('back again', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Expect('code when coming back', '');
        Observer.Expect('action', 'action new,modified new~new,modified new;');
        Observer.Expect('after the action', 'B|new|modified new|1');
        Observer.Expect('back again', 'B|new|modified new|1');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_ChangedByTestCode_SecondEdit_RecAndXRec()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('second');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate second,modified new~new,modified new;');
        Observer.Expect('save', 'modify second,modified new~new,modified new;');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_ChangedByTestCode_FirstValueTypedAgain_RecAndXRec()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Value.SetValue('');
        Observer.Observe('validate', Log.Take());
        Rows.Next();
        Observer.Observe('save', Log.Take());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Expect('code when coming back', '');
        Observer.Expect('validate', 'validate ,modified new~new,modified new;');
        Observer.Expect('save', 'modify ,modified new~new,modified new;');
        Observer.Expect('stored', '|modified ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_ChangedByTestCode_Action_RecAndXRec()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Log.Take();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Observe('code when coming back', Log.Take());
        Rows.Look.Invoke();
        Observer.Observe('action', Log.Take());
        Observer.Observe('after the action', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Previous();
        Rows.Next();
        Observer.Observe('back again', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Expect('code when coming back', '');
        Observer.Expect('action', 'action new,modified new~new,modified new;');
        Observer.Expect('after the action', 'B|other|by test code|1');
        Observer.Expect('back again', 'B|other|by test code|1');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_ActionOnAnotherRow_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Rows.Look.Invoke();
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Expect('back', 'B|other|by test code|1');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Plain_GoToKey_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again Plain";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.GoToKey('C');
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.GoToKey('B');
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Expect('off', 'C|||3');
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Find_ChangedByTestCode_Action_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again Find";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        ChangeRow('B');
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Look.Invoke();
        Observer.Observe('action', Log.Take());
        Observer.Observe('after the action', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('action', 'action new,modified new~new,modified new;');
        Observer.Expect('after the action', 'B|other|by test code|1|read other');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_45Rows_OpenedOnTheFirst_NextOntoTheLastRowHeld()
    var
        Rows: TestPage "LRU List";
        I: Integer;
    begin
        Initialize();
        AddRows(45);
        Rows.OpenEdit();
        for I := 1 to 19 do
            Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Value.SetValue('second');
        Rows.Next();
        Observer.Observe('stored', StoredRow(RowNo(20)));
        Observer.Expect('off', 'C1019|||45');
        Observer.Expect('back', 'C1020|new|modified new|1');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_45Rows_OpenedOnTheFirst_PreviousOntoTheTopRow()
    var
        Rows: TestPage "LRU List";
        I: Integer;
    begin
        Initialize();
        AddRows(45);
        Rows.OpenEdit();
        for I := 1 to 20 do
            Rows.Previous();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Expect('off', 'B|||45');
        Observer.Expect('back', 'A|new|modified new|1');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_60Rows_OpenedInTheMiddle_NextOntoTheLastRowHeld()
    var
        Row: Record "LRU Row";
        Rows: TestPage "LRU List";
        I: Integer;
    begin
        Initialize();
        AddRows(60);
        Row.Get(RowNo(30));
        Rows.Trap();
        Page.Run(Page::"LRU List", Row);
        for I := 1 to 19 do
            Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Value.SetValue('second');
        Rows.Next();
        Observer.Observe('stored', StoredRow(RowNo(49)));
        Observer.Expect('off', 'C1048|||60');
        Observer.Expect('back', 'C1049|new|modified new|1');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_60Rows_OpenedInTheMiddle_PreviousOntoTheTopRow()
    var
        Row: Record "LRU Row";
        Rows: TestPage "LRU List";
        I: Integer;
    begin
        Initialize();
        AddRows(60);
        Row.Get(RowNo(30));
        Rows.Trap();
        Page.Run(Page::"LRU List", Row);
        for I := 1 to 20 do
            Rows.Previous();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Expect('off', 'C1011|||60');
        Observer.Expect('back', 'C1010|new|modified new|1');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_List_45Rows_OpenedOnTheFirst_First()
    var
        Rows: TestPage "LRU List";
    begin
        Initialize();
        AddRows(45);
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.First();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Expect('off', 'B|||45');
        Observer.Expect('back', 'A|new|modified new|1');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_FindNext_45Rows_OpenedOnTheFirst_NextOntoTheLastRowHeld()
    var
        Rows: TestPage "LRU Again FindNext";
        I: Integer;
    begin
        Initialize();
        AddRows(45);
        Rows.OpenEdit();
        for I := 1 to 19 do
            Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Value.SetValue('second');
        Rows.Next();
        Observer.Observe('stored', StoredRow(RowNo(20)));
        Observer.Expect('off', 'C1019|||45|read ');
        Observer.Expect('back', 'C1020|new|modified new|1|read ');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_FindNext_45Rows_OpenedOnTheFirst_PreviousOntoTheTopRow()
    var
        Rows: TestPage "LRU Again FindNext";
        I: Integer;
    begin
        Initialize();
        AddRows(45);
        Rows.OpenEdit();
        for I := 1 to 20 do
            Rows.Previous();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('off', 'B|||45|read ');
        Observer.Expect('back', 'A|new|modified new|1|read ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_FindNext_60Rows_OpenedInTheMiddle_NextOntoTheLastRowHeld()
    var
        Row: Record "LRU Row";
        Rows: TestPage "LRU Again FindNext";
        I: Integer;
    begin
        Initialize();
        AddRows(60);
        Row.Get(RowNo(30));
        Rows.Trap();
        Page.Run(Page::"LRU Again FindNext", Row);
        for I := 1 to 19 do
            Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Previous();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Next();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Value.SetValue('second');
        Rows.Next();
        Observer.Observe('stored', StoredRow(RowNo(49)));
        Observer.Expect('off', 'C1048|||60|read ');
        Observer.Expect('back', 'C1049|new|modified new|1|read ');
        Observer.Expect('stored', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_FindNext_60Rows_OpenedInTheMiddle_PreviousOntoTheTopRow()
    var
        Row: Record "LRU Row";
        Rows: TestPage "LRU Again FindNext";
        I: Integer;
    begin
        Initialize();
        AddRows(60);
        Row.Get(RowNo(30));
        Rows.Trap();
        Page.Run(Page::"LRU Again FindNext", Row);
        for I := 1 to 20 do
            Rows.Previous();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('off', 'C1011|||60|read ');
        Observer.Expect('back', 'C1010|new|modified new|1|read ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_FindNext_45Rows_OpenedOnTheFirst_First()
    var
        Rows: TestPage "LRU Again FindNext";
    begin
        Initialize();
        AddRows(45);
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.First();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('off', 'B|||45|read ');
        Observer.Expect('back', 'A|new|modified new|1|read ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_ListPlus_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again ListPlus";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_FindNext_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again FindNext";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Descending_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again Desc";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'A|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_DelayedInsert_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again Delayed";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_NoInsert_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again NoInsert";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_PageExtension_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again ExtBase";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'C|||3');
        Observer.Expect('back', 'B|new|modified new|1');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_ModifiesItself_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again ModOwn";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Card_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again Card";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('stored', StoredRow('B'));
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|1|read ');
        Observer.Expect('stored', 'new|modified new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_Temporary_NextPrevious_ShowsTheStoredRow()
    var
        Rows: TestPage "LRU Again Temp";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('off', 'C|||3|read ');
        Observer.Expect('back', 'B|new|modified new|0|read ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_OtherKey_FirstRow_StaysFirst()
    var
        Rows: TestPage "LRU Again Key";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Observer.Observe('off', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('answer', Format(Rows.Previous()));
        Observer.Observe('still', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('off', 'B|||3|read ');
        Observer.Expect('back', 'A|new|modified new|1|read ');
        Observer.Expect('answer', 'No');
        Observer.Expect('still', 'A|new|modified new|1|read ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_OtherKey_FirstRow_Action_TakesItsNewPlace()
    var
        Rows: TestPage "LRU Again Key";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Look.Invoke();
        Observer.Observe('after the action', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('answer', Format(Rows.Previous()));
        Observer.Observe('above', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('back', 'A|new|modified new|1|read ');
        Observer.Expect('after the action', 'A|new|modified new|1|read new');
        Observer.Expect('answer', 'Yes');
        Observer.Expect('above', 'C|||2|read ');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_OtherKey_45Rows_FirstRow_LastPrevious_TakesItsNewPlace()
    var
        Rows: TestPage "LRU Again Key";
    begin
        Initialize();
        AddRows(45);
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Observer.Observe('back', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Rows.Last();
        Observer.Observe('last', Rows."No.".Value() + '|' + Rows.Value.Value());
        Observer.Observe('answer', Format(Rows.Previous()));
        Observer.Observe('above', Rows."No.".Value() + '|' + Rows.Value.Value());
        Observer.Expect('back', 'A|new|modified new|1|read ');
        Observer.Expect('last', 'A|new');
        Observer.Expect('answer', 'Yes');
        Observer.Expect('above', 'C1045|');
        Observer.Verify();
    end;

    [Test]
    procedure EditedRow_OtherKey_FirstRow_Previous_StaysFirst()
    var
        Rows: TestPage "LRU Again Key";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Observer.Observe('answer', Format(Rows.Previous()));
        Observer.Observe('row', Rows."No.".Value() + '|' + Rows.Value.Value());
        Observer.Expect('answer', 'No');
        Observer.Expect('row', 'A|new');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_FirstRow_SecondEdit_Previous_SavesNothing()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Value.SetValue('new');
        Rows.Next();
        Rows.Previous();
        Rows.Value.SetValue('second');
        Log.Take();
        Observer.Observe('answer', Format(Rows.Previous()));
        Observer.Observe('row', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Observe('code of Previous', Log.Take());
        Observer.Observe('stored', StoredRow('A'));
        Rows.Next();
        Observer.Observe('code of Next', Log.Take());
        Observer.Observe('stored after Next', StoredRow('A'));
        Observer.Expect('answer', 'No');
        Observer.Expect('row', 'A|second|modified new|1|read ');
        Observer.Expect('code of Previous', '');
        Observer.Expect('stored', 'new|modified new');
        Observer.Expect('code of Next', 'modify second,modified new~new,modified new;');
        Observer.Expect('stored after Next', 'second|modified second');
        Observer.Verify();
    end;

    [Test]
    procedure SavedRow_GoToKeyOntoItself_Action_FlowFieldCalculated()
    var
        Rows: TestPage "LRU Again List";
    begin
        Initialize();
        Rows.OpenEdit();
        Rows.Next();
        Rows.Value.SetValue('new');
        Rows.GoToKey('B');
        Rows.Look.Invoke();
        Observer.Observe('after the action', Rows."No.".Value() + '|' + Rows.Value.Value() + '|' + Rows.Note.Value() + '|' + Rows."Same Value".Value() + '|' + Rows.Shown.Value());
        Observer.Expect('after the action', 'B|new|modified new|1|read new');
        Observer.Verify();
    end;
}

codeunit 70620 "LRU Observer"
{
    var
        Got: Text;
        Want: Text;

    procedure Observe(Name: Text; Value: Text)
    begin
        Got += Name + '=' + Value + ' ';
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Want += Name + '=' + Value + ' ';
    end;

    procedure Verify()
    var
        Shown: Text;
        Expected: Text;
    begin
        Shown := Got;
        Expected := Want;
        Got := '';
        Want := '';
        if Shown <> Expected then
            Error('expected %1, shown %2', Expected, Shown);
    end;
}
