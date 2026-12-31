table 50200 "RN Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Txt; Text[30]) { }
        field(3; Kind; Code[10]) { }
        field(4; Note; Text[30])
        {
            trigger OnValidate()
            var
                Change: Codeunit "RN Change";
            begin
                if Note = 'table' then
                    Change.Txt('X', 'tval');
            end;
        }
    }
    keys { key(PK; "No.") { } }

    procedure Up(): Text
    begin
        exit('f:' + Txt);
    end;
}

table 50201 "RN Line"
{
    fields
    {
        field(1; Owner; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Txt; Text[30]) { }
    }
    keys { key(PK; Owner, "Line No.") { } }
}

codeunit 50200 "RN Log"
{
    SingleInstance = true;

    var
        Buf: Text;

    procedure Add(T: Text)
    begin
        Buf += T + ' ';
    end;

    procedure Take() T: Text
    begin
        T := Buf.Trim();
        Buf := '';
    end;
}

codeunit 50201 "RN Change"
{
    procedure Txt(No: Code[10]; NewTxt: Text)
    var
        Row: Record "RN Row";
    begin
        Row.Get(No);
        Row.Txt := CopyStr(NewTxt, 1, 30);
        Row.Modify();
    end;

    procedure Kind(No: Code[10]; NewKind: Code[10])
    var
        Row: Record "RN Row";
    begin
        Row.Get(No);
        Row.Kind := NewKind;
        Row.Txt := 'kind';
        Row.Modify();
    end;
}

page 50200 "RN Card"
{
    PageType = Card;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            field(Fn; Rec.Up()) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Own)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F(' + Which + ')');
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50201 "RN Filtered"
{
    PageType = Card;
    SourceTable = "RN Row";
    SourceTableView = where(Kind = const('A'));

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('Z');
    end;
}

page 50202 "RN Jump"
{
    PageType = Card;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnFindRecord(Which: Text): Boolean
    var
        Row: Record "RN Row";
    begin
        Log.Add('F(' + Which + ')');
        if Row.Get('X') and (Row.Txt <> 'old') then begin
            Rec.Get('Y');
            exit(true);
        end;
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50203 "RN Modify Card"
{
    PageType = Card;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M' + Rec."No.");
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50204 "RN ListPlus"
{
    PageType = ListPlus;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50205 "RN Worksheet"
{
    PageType = Worksheet;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Txt; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50206 "RN Lines"
{
    PageType = ListPart;
    SourceTable = "RN Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Txt; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('pG' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('pC' + Format(Rec."Line No."));
    end;
}

page 50207 "RN Doc"
{
    PageType = Document;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
            part(Lines; "RN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Owner = field("No.");
            }
        }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50208 "RN Extended"
{
    PageType = Card;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
        }
    }
}

pageextension 50200 "RN Extended Ext" extends "RN Extended"
{
    var
        Log: Codeunit "RN Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('xG' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('xC' + Rec."No.");
    end;
}

page 50209 "RN Dialog"
{
    PageType = StandardDialog;

    layout
    {
        area(Content)
        {
            field(Pick; Pick)
            {
                ApplicationArea = All;
                trigger OnValidate()
                var
                    Change: Codeunit "RN Change";
                begin
                    Change.Txt('X', 'modal');
                end;
            }
        }
    }

    var
        Pick: Text;
}

page 50210 "RN Writer"
{
    PageType = Card;
    SourceTable = "RN Line";

    layout
    {
        area(Content)
        {
            field(Hit; Hit)
            {
                ApplicationArea = All;
                trigger OnLookup(var Text: Text): Boolean
                begin
                    Change.Txt('X', 'lookup');
                end;

                trigger OnDrillDown()
                begin
                    Change.Txt('X', 'drill');
                end;

                trigger OnAssistEdit()
                begin
                    Change.Txt('X', 'assist');
                end;
            }
            field(Kind; Rec.Txt) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PutX)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Change.Txt('X', 'var');
                end;
            }
            action(Ref)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Ref: RecordRef;
                begin
                    Ref.Open(Database::"RN Row");
                    Ref.Field(1).SetRange('X');
                    Ref.FindFirst();
                    Ref.Field(2).Value('ref');
                    Ref.Modify();
                end;
            }
            action(Ren)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Row: Record "RN Row";
                begin
                    Row.Get('X');
                    Row.Rename('X2');
                end;
            }
            action(Del)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Row: Record "RN Row";
                begin
                    Row.Get('X');
                    Row.Delete();
                end;
            }
            action(DelLine)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Line: Record "RN Line";
                begin
                    Line.Get('X', 1);
                    Line.Delete();
                end;
            }
            action(Ins)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Row: Record "RN Row";
                begin
                    Row."No." := 'W';
                    Row.Insert();
                end;
            }
            action(Fail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Change.Txt('X', 'fail');
                    Commit();
                    Error('stop');
                end;
            }
            action(Out)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Change.Kind('X', 'B');
                end;
            }
            action(Modal)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Commit();
                    Page.RunModal(Page::"RN Dialog");
                end;
            }
        }
    }

    var
        Hit: Text;
        Change: Codeunit "RN Change";
}
