// What a test chose and what the triggers logged.
codeunit 61000 "QPE State"
{
    SingleInstance = true;

    var
        Trace: Text;
        PageForm: Text;
        ExtForm: Text;

    procedure Start(NewPageForm: Text; NewExtForm: Text)
    begin
        Trace := '';
        PageForm := NewPageForm;
        ExtForm := NewExtForm;
    end;

    procedure Log(Entry: Text)
    begin
        Trace += Entry + ';';
    end;

    procedure GetTrace(): Text
    begin
        exit(Trace);
    end;

    procedure Form(): Text
    begin
        exit(PageForm);
    end;

    procedure Ext(): Text
    begin
        exit(ExtForm);
    end;

    procedure AddRow(Id: Integer)
    var
        Row: Record "QPR Row";
    begin
        Row.Id := Id;
        Row.Insert();
    end;

    procedure SetFalse(var Value: Boolean)
    begin
        Value := false;
    end;

    procedure SetTrue(var Value: Boolean)
    begin
        Value := true;
    end;

    procedure Show(var Value: Boolean)
    begin
        Log(Format(Value));
    end;
}

page 61001 "QPE Unnamed"
{
    PageType = Card;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        State: Codeunit "QPE State";
        I: Integer;
    begin
        State.Log('Q');
        case State.Form() of
            'plain':
                exit;
            'loop':
                for I := 1 to 3 do
                    if I = 2 then
                        exit;
            'while':
                while true do
                    exit;
            'repeat':
                repeat
                    exit;
                until false;
            'false':
                exit(false);
        end;
    end;

    trigger OnClosePage()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('C');
    end;
}

page 61002 "QPE Named"
{
    PageType = Card;

    trigger OnQueryClosePage(CloseAction: Action) Ok: Boolean
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Q');
        case State.Form() of
            'plain':
                exit;
            'falseplain':
                begin
                    Ok := false;
                    exit;
                end;
            'varfalse':
                State.SetFalse(Ok);
            'varfalseplain':
                begin
                    State.SetFalse(Ok);
                    exit;
                end;
            'varshow':
                State.Show(Ok);
            'giventhenvar':
                begin
                    Ok := false;
                    State.SetTrue(Ok);
                end;
            'clear':
                Clear(Ok);
        end;
    end;

    trigger OnClosePage()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('C');
    end;
}

page 61003 "QPE List"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableView = where(Number = const(1));

    layout
    {
        area(Content) { repeater(Rows) { field(Number; Rec.Number) { ApplicationArea = All; } } }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Q');
        exit;
    end;
}

page 61004 "QPE Base"
{
    PageType = Card;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Q');
        if State.Form() = 'false' then
            exit(false);
    end;

    trigger OnClosePage()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('C');
    end;
}

pageextension 61004 "QPE Base Ext" extends "QPE Base"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        State: Codeunit "QPE State";
    begin
        State.Log('X');
        if State.Ext() = 'plain' then
            exit;
        if State.Ext() = 'false' then
            exit(false);
    end;
}

page 61005 "QPE Base Named"
{
    PageType = Card;

    trigger OnClosePage()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('C');
    end;
}

pageextension 61005 "QPE Base Named Ext" extends "QPE Base Named"
{
    trigger OnQueryClosePage(CloseAction: Action) Ok: Boolean
    var
        State: Codeunit "QPE State";
    begin
        State.Log('X');
        case State.Ext() of
            'plain':
                exit;
            'false':
                Ok := false;
            'varfalse':
                State.SetFalse(Ok);
            'clear':
                begin
                    Ok := true;
                    Clear(Ok);
                end;
            'clearonly':
                Clear(Ok);
        end;
    end;
}

report 61007 "QPE Report False"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ChoiceCtl; Choice) { ApplicationArea = All; }
            }
        }

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            State: Codeunit "QPE State";
        begin
            State.Log('Q');
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Pre');
    end;

    var
        Choice: Text;
}

report 61006 "QPE Report"
{
    ProcessingOnly = true;

    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            State: Codeunit "QPE State";
        begin
            State.Log('Q');
            exit;
        end;

        trigger OnClosePage()
        var
            State: Codeunit "QPE State";
        begin
            State.Log('C');
        end;
    }

    trigger OnPreReport()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Pre');
    end;
}
