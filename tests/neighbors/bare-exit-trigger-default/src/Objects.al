table 78640 "Neighbors BE Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 78641 "Neighbors BE State"
{
    SingleInstance = true;

    var
        M: Text;
        T: Text;

    procedure Init(NewMode: Text)
    begin
        M := NewMode;
        T := '';
    end;

    procedure Mode(): Text
    begin
        exit(M);
    end;

    procedure Log(S: Text)
    begin
        T += S + ';';
    end;

    procedure LogVar(var B: Boolean)
    begin
        Log(Format(B));
    end;

    procedure Trace(): Text
    begin
        exit(T);
    end;
}

page 78642 "Neighbors BE Close"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('q');
        case S.Mode() of
            'bare':
                exit;
            'ifbare':
                begin
                    if S.Mode() <> '' then
                        exit;
                    exit(false);
                end;
            'false':
                exit(false);
        end;
    end;
}

page 78643 "Neighbors BE CloseBase"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('q');
        exit;
    end;
}

pageextension 78643 "Neighbors BE CloseExt" extends "Neighbors BE CloseBase"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('eq');
        exit;
    end;
}

report 78644 "Neighbors BE Report"
{
    ProcessingOnly = true;
    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            S: Codeunit "Neighbors BE State";
        begin
            S.Log('q');
            exit;
        end;
    }

    trigger OnPreReport()
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('pre');
    end;
}

page 78645 "Neighbors BE Value"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('i');
        if S.Mode() = 'bare' then
            exit;
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('m');
        if S.Mode() = 'bare' then
            exit;
        exit(true);
    end;
}

page 78646 "Neighbors BE Only"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('i');
        exit;
    end;

    trigger OnModifyRecord(): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('m');
        exit;
    end;
}

page 78647 "Neighbors BE ExtBase"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('i');
        if S.Mode() = 'bare' then
            exit;
        exit(true);
    end;
}

pageextension 78647 "Neighbors BE ExtBare" extends "Neighbors BE ExtBase"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('ei');
        if S.Mode() = 'bare' then
            exit;
        exit(true);
    end;
}

page 78648 "Neighbors BE ReadBase"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}

pageextension 78648 "Neighbors BE ExtRead" extends "Neighbors BE ReadBase"
{
    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log(Format(Result));
        if S.Mode() = 'not' then
            Result := not Result;
    end;

    trigger OnModifyRecord() Result: Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        if S.Mode() = 'not' then
            Result := not Result;
    end;
}

page 78649 "Neighbors BE Named"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('i');
        case S.Mode() of
            'read':
                S.Log(Format(Result));
            'untaken':
                if S.Mode() = 'zz' then
                    Result := false;
            'taken':
                if S.Mode() = 'taken' then
                    Result := true;
            'self':
                Result := Result;
            'not':
                Result := not Result;
            'exitread':
                exit(Result);
            'var':
                S.LogVar(Result);
            'clear':
                Clear(Result);
        end;
    end;

    trigger OnModifyRecord() Result: Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        S.Log('m');
        case S.Mode() of
            'read':
                S.Log(Format(Result));
            'var':
                S.LogVar(Result);
            'not':
                Result := not Result;
            'clear':
                Clear(Result);
        end;
    end;
}

page 78650 "Neighbors BE TopAssign"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";
    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean) Result: Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        Result := true;
        S.Log(Format(Result));
    end;
}
