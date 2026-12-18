// Round 7 of the TableRelation lookup from a List: the plain page "NB7 Codes" (corpus fixture "CEM Codes") and the page without
// trigger "NB7 Codes N" with a CardPageID ("CEM Codes N") from the new row of an origin List whose OnInsertRecord and table read as
// the fixtures' ("NB7 List" over "NB7 Row" = "CEM List", "CEM Row"; "NB7 List Y", "NB7 List Y S" over "NB7 Row Y" = "CEM List Y",
// "CEM List Y S", "CEM Row Y"), and origins that differ in one fact ("NB7 List NoIns": no OnInsertRecord; "NB7 List Diff": its
// OnInsertRecord sets a field). Handler modes: 0 returns, 1 OK, 2 Cancel, 3 Close(), 4 raises, 5 OK then raises, 6 Cancel then
// raises, 7 Close() then raises, 8 GoToKey to the second row then OK, 20 to 23: change the code table (C2 modified, C2 deleted,
// C15 inserted, C1 deleted), then GoToKey C2 and OK; 9 to 12: GoToKey C2 then return, Close(), Cancel, OK then raises. Source: veto,
// query, close, confirm, insrec. Kind pnew_failins: the new row R9 with the name FAILINS typed first (the table's OnInsert raises).

codeunit 53000 "NB7 Cfg"
{
    SingleInstance = true;

    var
        Source: Text;
        Scope: Text;
        HandlerMode: Integer;
        Lines: Text;
        VetoUsed: Boolean;

    procedure Set(NewSource: Text; NewScope: Text; NewMode: Integer)
    begin
        Source := NewSource;
        Scope := NewScope;
        HandlerMode := NewMode;
        Lines := '';
        VetoUsed := false;
    end;

    procedure Quiet()
    begin
        Source := 'none';
    end;

    procedure Mode(): Integer
    begin
        exit(HandlerMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + '; ';
    end;

    procedure Peek(): Text
    begin
        exit(Lines);
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;

    local procedure Active(Where: Text; What: Text): Boolean
    begin
        exit((Source = What) and (Scope = Where));
    end;

    procedure Query(Where: Text; CloseAction: Action): Boolean
    begin
        Add('Q-' + Where + ' ' + Format(CloseAction));
        if Active(Where, 'query') then
            Error('CEM query close error');
        if Active(Where, 'veto') then
            exit(false);
        if Active(Where, 'vetoonce') and not VetoUsed then begin
            VetoUsed := true;
            exit(false);
        end;
        exit(true);
    end;

    procedure Closed(Where: Text)
    var
        Answer: Boolean;
    begin
        Add('C-' + Where);
        if Active(Where, 'close') then
            Error('CEM close page error');
        if Active(Where, 'confirm') then begin
            Answer := Confirm('CEM close confirm?');
            Add('C-' + Where + ' confirm=' + Format(Answer));
        end;
    end;

    procedure ModRec(Where: Text; NameValue: Text)
    begin
        Add('M-' + Where + ' ' + NameValue);
        if Active(Where, 'modrec') then
            Error('CEM page modify error');
    end;

    procedure InsRec(Where: Text; NameValue: Text)
    begin
        Add('I-' + Where + ' ' + NameValue);
        if Active(Where, 'insrec') then
            Error('CEM page insert error');
    end;
}


table 53100 "NB7 Code"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB7 Codes";
    DrillDownPageId = "NB7 Codes";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 53101 "NB7 Code N"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB7 Codes N";
    DrillDownPageId = "NB7 Codes N";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 53102 "NB7 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
        field(4; Ref; Code[10]) { TableRelation = "NB7 Code"; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Cfg: Codeunit "NB7 Cfg";
    begin
        Cfg.Add('T-ins ' + Rec."Code" + ' ' + Rec.Name);
        if Rec.Name = 'FAILINS' then
            Error('CEM table insert refused');
    end;

    trigger OnModify()
    var
        Cfg: Codeunit "NB7 Cfg";
    begin
        Cfg.Add('T-mod ' + Rec."Code" + ' ' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('CEM table modify refused');
    end;
}

table 53103 "NB7 Row Y"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Ref; Code[10]) { TableRelation = "NB7 Code N"; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

page 53090 "NB7 Code Card"
{
    PageType = Card;
    SourceTable = "NB7 Code N";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
        }
    }
}

page 53100 "NB7 Codes"
{
    PageType = List;
    SourceTable = "NB7 Code";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codes', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codes');
    end;
}

page 53101 "NB7 Codes N"
{
    PageType = List;
    SourceTable = "NB7 Code N";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    CardPageID = "NB7 Code Card";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }
}

page 53110 "NB7 List"
{
    PageType = List;
    SourceTable = "NB7 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('list', Rec.Name);
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Cfg.InsRec('list', Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('list', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('list');
    end;
}

page 53111 "NB7 List NoIns"
{
    PageType = List;
    SourceTable = "NB7 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('list', Rec.Name);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('list', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('list');
    end;
}

page 53112 "NB7 List Diff"
{
    PageType = List;
    SourceTable = "NB7 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('list', Rec.Name);
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Cfg.InsRec('list', Rec.Name);
        Rec.Name := 'diff';
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('list', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('list');
    end;
}

page 53113 "NB7 List Y"
{
    PageType = List;
    SourceTable = "NB7 Row Y";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('listy', Rec.Name + ' ' + Rec.Ref);
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Cfg.InsRec('listy', Rec.Name + ' ' + Rec.Ref);
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('listy', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('listy');
    end;
}

page 53114 "NB7 List Y S"
{
    PageType = List;
    SourceTable = "NB7 Row Y";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('listyS', Rec.Name + ' ' + Rec.Ref);
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Cfg.InsRec('listyS', Rec.Name + ' ' + Rec.Ref);
        Rec.Name := 'set-by-insert';
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('listyS', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('listyS');
    end;
}

table 53104 "NB7 Row Y T"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Ref; Code[10]) { TableRelation = "NB7 Code N"; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Cfg: Codeunit "NB7 Cfg";
        Sw: Codeunit "CEM Draft Switch";
    begin
        Cfg.Add('T-insyT ' + Rec."Code" + ' ' + Rec.Name + ' ' + Rec.Ref);
        case Sw.Kind() of
            'err':
                Error('CEM table insert refused');
            'set':
                Rec.Name := 'set-by-table-insert';
        end;
    end;
}

page 53115 "NB7 List Y T"
{
    PageType = List;
    SourceTable = "NB7 Row Y T";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";
        Sw: Codeunit "CEM Draft Switch";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('listyT', Rec.Name + ' ' + Rec.Ref);
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Cfg.InsRec('listyT', Rec.Name + ' ' + Rec.Ref);
        case Sw.Kind() of
            'lset':
                Rec.Name := 'set-by-page-insert';
            'false':
                exit(false);
        end;
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('listyT', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('listyT');
    end;
}

page 53116 "NB7 List Y T Expr"
{
    PageType = List;
    SourceTable = "NB7 Row Y T";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; NameText) { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        NameText: Text;
        Cfg: Codeunit "NB7 Cfg";
        Sw: Codeunit "CEM Draft Switch";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('listyT', Rec.Name + ' ' + Rec.Ref);
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Cfg.InsRec('listyT', Rec.Name + ' ' + Rec.Ref);
        case Sw.Kind() of
            'lset':
                Rec.Name := 'set-by-page-insert';
            'false':
                exit(false);
        end;
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('listyT', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('listyT');
    end;
}

page 53117 "NB7 List Y T Other"
{
    PageType = List;
    SourceTable = "NB7 Row Y T";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec."Code") { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";
        Sw: Codeunit "CEM Draft Switch";

    trigger OnModifyRecord(): Boolean
    begin
        Cfg.ModRec('listyT', Rec.Name + ' ' + Rec.Ref);
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Cfg.InsRec('listyT', Rec.Name + ' ' + Rec.Ref);
        case Sw.Kind() of
            'lset':
                Rec.Name := 'set-by-page-insert';
            'false':
                exit(false);
        end;
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('listyT', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('listyT');
    end;
}

codeunit 53097 "CEM Draft Switch"
{
    SingleInstance = true;

    var
        KindOf: Text;

    procedure Set(NewKind: Text)
    begin
        KindOf := NewKind;
    end;

    procedure Kind(): Text
    begin
        exit(KindOf);
    end;
}

codeunit 53099 "NB7 Help"
{
    var
        Cfg: Codeunit "NB7 Cfg";

    local procedure Fill(Rows: Integer)
    var
        CodeP: Record "NB7 Code";
        CodeN: Record "NB7 Code N";
        i: Integer;
    begin
        CodeP.DeleteAll();
        CodeN.DeleteAll();
        for i := 1 to Rows do begin
            CodeP."Code" := 'C' + Format(i);
            CodeP.Insert();
            CodeN."Code" := 'C' + Format(i);
            CodeN.Insert();
        end;
    end;

    local procedure FillDescriptions()
    var
        CodeP: Record "NB7 Code";
    begin
        if CodeP.FindSet() then
            repeat
                CodeP.Description := 'desc' + CodeP."Code";
                CodeP.Modify();
            until CodeP.Next() = 0;
    end;

    local procedure Setup(Kind: Text; Rows: Integer; Held: Text; Mode: Integer; Source: Text; Scope: Text)
    var
        Row: Record "NB7 Row";
        RowY: Record "NB7 Row Y";
        RowT: Record "NB7 Row Y T";
        Sw: Codeunit "CEM Draft Switch";
    begin
        Fill(Rows);
        if Mode in [25, 26] then
            FillDescriptions();
        Row.DeleteAll();
        RowY.DeleteAll();
        RowT.DeleteAll();
        Sw.Set('');
        if Kind = 'tnew' then begin
            RowT."Code" := 'Y1';
            RowT.Name := 'start';
            RowT.Insert();
            if Source in ['lset', 'false', 'err', 'set'] then begin
                Sw.Set(Source);
                Source := 'none';
            end;
        end else
        if not (Kind in ['ynew_empty', 'ynew_opennew_empty']) then begin
            if Kind.StartsWith('y') then begin
                RowY."Code" := 'Y1';
                RowY.Name := 'start';
                RowY.Insert();
                if Kind = 'ynew_next' then begin
                    RowY."Code" := 'Y2';
                    RowY.Name := 'second';
                    RowY.Insert();
                end;
            end else begin
                Row."Code" := 'R1';
                Row.Name := 'start';
                Row.Ref := CopyStr(Held, 1, 10);
                Row.Insert();
            end;
        end;
        Commit();
        Cfg.Set(Source, Scope, Mode);
    end;

    local procedure RowsText(): Text
    var
        Row: Record "NB7 Row";
        RowY: Record "NB7 Row Y";
        RowT: Record "NB7 Row Y T";
        Result: Text;
    begin
        if RowT.FindSet() then
            repeat
                Result += RowT."Code" + '=' + RowT.Name + '/' + RowT.Ref + ' ';
            until RowT.Next() = 0;
        if Row.FindSet() then
            repeat
                Result += Row."Code" + '=' + Row.Name + '/' + Row.Ref + ' ';
            until Row.Next() = 0;
        if RowY.FindSet() then
            repeat
                Result += RowY."Code" + '=' + RowY.Name + '/' + RowY.Ref + ' ';
            until RowY.Next() = 0;
        exit(Result + '(' + Format(Row.Count() + RowY.Count() + RowT.Count()) + ')');
    end;

    local procedure Observe(Value: Text; CloseList: Boolean; var Closed: Text): Text
    begin
        Closed := Cfg.Take();
        exit('value=' + Value + ' | ' + Closed + '| ' + RowsText());
    end;

    /// Kind: pnew, pnew_noins, pnew_diff (plain page, new row R9 of the origin "NB7 List", "NB7 List NoIns", "NB7 List Diff"),
    /// pedit, pview (plain page, the stored row R1, OpenEdit or OpenView), ynew, ynew_s, ynew_empty, ynew_next, ynew_opennew
    /// (page without trigger, new row Y9 of "NB7 List Y" or "NB7 List Y S", on an empty table, after Next(), or from OpenNew).
    procedure Run(Kind: Text; Rows: Integer; Mode: Integer; Source: Text; Scope: Text; CloseList: Boolean): Text
    var
        L: TestPage "NB7 List";
        LN: TestPage "NB7 List NoIns";
        LD: TestPage "NB7 List Diff";
        LY: TestPage "NB7 List Y";
        LS: TestPage "NB7 List Y S";
        LT: TestPage "NB7 List Y T";
        Result: Text;
        Closed: Text;
    begin
        Setup(Kind, Rows, '', Mode, Source, Scope);
        case Kind of
            'pnew':
                begin
                    L.OpenEdit();
                    L.New();
                    L."Code".SetValue('R9');
                    L.Ref.Lookup();
                    Result := Observe(L.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        L.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'pnew_failins':
                begin
                    L.OpenEdit();
                    L.New();
                    L.Name.SetValue('FAILINS');
                    L."Code".SetValue('R9');
                    L.Ref.Lookup();
                    Result := Observe(L.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        L.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'pnew_noins':
                begin
                    LN.OpenEdit();
                    LN.New();
                    LN."Code".SetValue('R9');
                    LN.Ref.Lookup();
                    Result := Observe(LN.Ref.Value(), CloseList, Closed);
                end;
            'pnew_diff':
                begin
                    LD.OpenEdit();
                    LD.New();
                    LD."Code".SetValue('R9');
                    LD.Ref.Lookup();
                    Result := Observe(LD.Ref.Value(), CloseList, Closed);
                end;
            'pedit':
                begin
                    L.OpenEdit();
                    L.First();
                    L.Ref.Lookup();
                    Result := Observe(L.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        L.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'pview':
                begin
                    L.OpenView();
                    L.First();
                    L.Ref.Lookup();
                    Result := Observe(L.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        L.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'ynew', 'ynew_empty':
                begin
                    LY.OpenEdit();
                    LY.New();
                    LY."Code".SetValue('Y9');
                    LY.Ref.Lookup();
                    Result := Observe(LY.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        LY.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'ynew_next':
                begin
                    LY.OpenEdit();
                    LY.Next();
                    LY.New();
                    LY."Code".SetValue('Y9');
                    LY.Ref.Lookup();
                    Result := Observe(LY.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        LY.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'ynew_opennew':
                begin
                    LY.OpenNew();
                    LY."Code".SetValue('Y9');
                    LY.Ref.Lookup();
                    Result := Observe(LY.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        LY.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'tnew':
                begin
                    LT.OpenEdit();
                    LT.New();
                    LT."Code".SetValue('Y9');
                    LT.Ref.Lookup();
                    Result := Observe(LT.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        LT.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
            'ynew_s':
                begin
                    LS.OpenEdit();
                    LS.New();
                    LS."Code".SetValue('Y9');
                    LS.Ref.Lookup();
                    Result := Observe(LS.Ref.Value(), CloseList, Closed);
                    if CloseList then begin
                        LS.Close();
                        Result += ' || ' + Cfg.Take() + '| ' + RowsText();
                    end;
                end;
        end;
        exit(Result);
    end;

    /// Two drafts on one List: the first lookup raised in its handler (the mark of that lookup belongs to the first draft), New()
    /// stores the first draft, and the insert of the second draft raises when the List closes.
    procedure RunTwoDrafts(): Text
    var
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Setup('pnew', 2, '', 4, 'none', 'none');
        L.OpenEdit();
        L.New();
        L."Code".SetValue('R9');
        asserterror L.Ref.Lookup();
        Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| ';
        ClearLastError();
        L.New();
        L."Code".SetValue('R8');
        Cfg.Set('insrec', 'list', 0);
        asserterror L.Close();
        Result += 'close=' + GetLastErrorCode() + ' ' + GetLastErrorText() + '| ' + RowsText();
        Cfg.Quiet();
        exit(Result);
    end;

    /// A lookup from the stored row R1 of the plain origin (three code rows) whose handler deletes C2 at the moment `Mode` says
    /// (21: before the GoToKey, 27: between the GoToKey and the OK, 28: after the OK), then the value of the field and the Close()
    /// of the List with the trigger log.
    procedure RunDeleteTiming(Mode: Integer): Text
    var
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Setup('pedit', 3, '', Mode, 'none', 'none');
        L.OpenEdit();
        L.First();
        asserterror L.Ref.Lookup();
        Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| ';
        ClearLastError();
        Result += 'value=' + L.Ref.Value() + ' ' + Cfg.Take() + '| ';
        L.Close();
        exit(Result + 'close ' + Cfg.Take() + '| ' + RowsText());
    end;

    /// A lookup from a List opened with OpenEdit or OpenView ('pedit', 'pview') whose handler of `Mode` may end with an error, caught:
    /// the code of the error with the log, then the value of the field and the Close() of the List.
    procedure RunCaught(Kind: Text; Rows: Integer; Mode: Integer): Text
    var
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Setup(Kind, Rows, '', Mode, 'none', 'none');
        if Kind = 'pview' then
            L.OpenView()
        else
            L.OpenEdit();
        L.First();
        asserterror L.Ref.Lookup();
        Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| ';
        ClearLastError();
        Result += 'value=' + L.Ref.Value() + ' ' + Cfg.Take() + '| ';
        L.Close();
        exit(Result + 'close ' + Cfg.Take() + '| ' + RowsText());
    end;

    /// Two drafts on one List, the second reached by moving to the new line: the first lookup raised in its handler, the first
    /// draft is stored when the cursor leaves it, and the insert of the second draft raises when the List closes.
    procedure RunTwoDraftsLanded(): Text
    var
        L: TestPage "NB7 List";
        Result: Text;
    begin
        Setup('pnew', 2, '', 4, 'none', 'none');
        L.OpenEdit();
        L.New();
        L."Code".SetValue('R9');
        asserterror L.Ref.Lookup();
        Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| ';
        ClearLastError();
        L.First();
        L.Last();
        L.Next();
        L."Code".SetValue('R8');
        Cfg.Set('insrec', 'list', 0);
        asserterror L.Close();
        Result += 'close=' + GetLastErrorCode() + ' ' + GetLastErrorText() + '| ' + RowsText();
        Cfg.Quiet();
        exit(Result);
    end;

    /// A lookup from a new row of a switched bare List whose table insert raises (Cancel), then a read of the field Name. Page: plain
    /// ("NB7 List Y T"), expr (its control Name is an expression), other (its control Name is bound to the field Code).
    procedure RunNameAfter(Variant: Text): Text
    var
        LT: TestPage "NB7 List Y T";
        LE: TestPage "NB7 List Y T Expr";
        LO: TestPage "NB7 List Y T Other";
        Result: Text;
    begin
        Setup('tnew', 3, '', 2, 'err', 'none');
        case Variant of
            'plain':
                begin
                    LT.OpenEdit();
                    LT.New();
                    LT."Code".SetValue('Y9');
                    asserterror LT.Ref.Lookup();
                    Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| name=' + LT.Name.Value();
                end;
            'expr':
                begin
                    LE.OpenEdit();
                    LE.New();
                    LE."Code".SetValue('Y9');
                    asserterror LE.Ref.Lookup();
                    Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| name=' + LE.Name.Value();
                end;
            'other':
                begin
                    LO.OpenEdit();
                    LO.New();
                    LO."Code".SetValue('Y9');
                    asserterror LO.Ref.Lookup();
                    Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| name=' + LO.Name.Value();
                end;
        end;
        exit(Result + ' ' + Cfg.Take() + '| ' + RowsText());
    end;

    /// A lookup from a new row that is expected to raise, then one more step on the origin List. Kind: pnew, pnew_failins (the
    /// plain origin; name FAILINS typed first), tnew (the switched bare origin). After: value, close, setvalue, next, end (the
    /// test ends with the List open).
    procedure RunAfter(Kind: Text; Rows: Integer; Mode: Integer; Source: Text; Scope: Text; After: Text): Text
    var
        L: TestPage "NB7 List";
        LT: TestPage "NB7 List Y T";
        Result: Text;
    begin
        Setup(Kind, Rows, '', Mode, Source, Scope);
        if Kind = 'tnew' then begin
            LT.OpenEdit();
            LT.New();
            LT."Code".SetValue('Y9');
            asserterror LT.Ref.Lookup();
            Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| ';
            case After of
                'value':
                    Result += 'value=' + LT.Ref.Value();
                'close':
                    LT.Close();
                'setvalue':
                    LT.Name.SetValue('x');
                'next':
                    LT.Next();
            end;
        end else begin
            L.OpenEdit();
            L.New();
            if Kind = 'pnew_failins' then
                L.Name.SetValue('FAILINS');
            L."Code".SetValue('R9');
            asserterror L.Ref.Lookup();
            Result := 'lookup=' + GetLastErrorCode() + ' ' + Cfg.Take() + '| ';
            case After of
                'value':
                    Result += 'value=' + L.Ref.Value();
                'close':
                    L.Close();
                'setvalue':
                    L.Name.SetValue('x');
                'next':
                    L.Next();
            end;
        end;
        exit(Result + ' ' + Cfg.Take() + '| ' + RowsText());
    end;

    [TryFunction]
    local procedure TryDesc(var P: TestPage "NB7 Codes"; var Result: Text)
    begin
        Result := P.Description.Value();
    end;

    [TryFunction]
    local procedure TryCode(var P: TestPage "NB7 Codes"; var Result: Text)
    begin
        Result := P."Code".Value();
    end;

    local procedure ReadCaught(var P: TestPage "NB7 Codes"; Field: Text)
    var
        Current: Text;
        Ok: Boolean;
    begin
        if Field = 'Code' then
            Ok := TryCode(P, Current)
        else
            Ok := TryDesc(P, Current);
        if Ok then
            Cfg.Add(Field + '=' + Current)
        else begin
            Cfg.Add(Field + ' read ' + GetLastErrorCode());
            ClearLastError();
        end;
    end;

    procedure ModalP(var P: TestPage "NB7 Codes")
    var
        Rl: Record "NB7 Code";
        Ot: Record "NB7 Code N";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
            12:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            15:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
            16:
                begin
                    P.OK().Invoke();
                    if Rl.Get('C1') then
                        Rl.Delete();
                end;
            17:
                begin
                    P.GoToKey('C1');
                    if P."Code".Value() = '' then
                        Error('NB blank');
                    P.OK().Invoke();
                end;
            13:
                begin
                    P.GoToKey('C2');
                    if P.Description.Value() = '' then
                        Error('NB blank');
                    P.OK().Invoke();
                end;
            14:
                begin
                    P.GoToKey('C2');
                    if P."Code".Value() = '' then
                        Error('NB blank');
                end;
            20:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            21:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            22:
                begin
                    Rl."Code" := 'C15';
                    Rl.Insert();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            23:
                begin
                    Rl.Get('C1');
                    Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            25:
                begin
                    P.GoToKey('C2');
                    Cfg.Add('desc=' + P.Description.Value());
                    P.OK().Invoke();
                end;
            26:
                begin
                    P.GoToKey('C2');
                    Cfg.Add('desc=' + P.Description.Value());
                end;
            27:
                begin
                    P.GoToKey('C2');
                    Rl.Get('C2');
                    Rl.Delete();
                    P.OK().Invoke();
                end;
            28:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Rl.Get('C2');
                    Rl.Delete();
                end;
            100:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                end;
            101:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.OK().Invoke();
                end;
            102:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.Close();
                end;
            103:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                end;
            104:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            105:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    P.Close();
                end;
            106:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                end;
            107:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            108:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.Close();
                end;
            109:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                end;
            110:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            111:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.Close();
                end;
            112:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                end;
            113:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.OK().Invoke();
                end;
            114:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.Close();
                end;
            115:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                end;
            116:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            117:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    P.Close();
                end;
            118:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                end;
            119:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            120:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.Close();
                end;
            121:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                end;
            122:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            123:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.Close();
                end;
            124:
                begin
                    Rl.Get('C1');
                    Rl.Delete();
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C9') then;
                    P.OK().Invoke();
                end;
            125:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C9') then;
                    P.OK().Invoke();
                end;
            126:
                begin
                    Rl.Get('C1');
                    Rl.Delete();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C1') then;
                    P.OK().Invoke();
                end;
            127:
                begin
                    Ot.Init();
                    Ot.Code := 'X1';
                    Ot.Insert();
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.OK().Invoke();
                end;
            128:
                begin
                    if P.GoToKey('C2') then;
                    Ot.Init();
                    Ot.Code := 'X1';
                    Ot.Insert();
                    if P.GoToKey('C1') then;
                    P.OK().Invoke();
                end;
            129:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    Ot.Init();
                    Ot.Code := 'X1';
                    Ot.Insert();
                    P.OK().Invoke();
                end;
            130:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.OK().Invoke();
                    Ot.Init();
                    Ot.Code := 'X1';
                    Ot.Insert();
                end;
            131:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                end;
            132:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Init();
                    Rl.Code := 'C3';
                    Rl.Insert();
                end;
            133:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Get('C1');
                    Rl.Delete();
                end;
            134:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Get('C2');
                    Rl.Delete();
                end;
            135:
                begin
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                end;
            136:
                begin
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Init();
                    Rl.Code := 'C3';
                    Rl.Insert();
                end;
            137:
                begin
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Get('C1');
                    Rl.Delete();
                end;
            138:
                begin
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Rl.Get('C2');
                    Rl.Delete();
                end;
            139:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('c2') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            140:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('c2') then;
                    if P.GoToKey('C2') then;
                end;
            141:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey(1) then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                end;
            142:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey(1) then;
                    if P.GoToKey('C2') then;
                end;
            143:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.OK();
                end;
            144:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C2') then;
                    P.Cancel();
                end;
            31 .. 35:
                begin
                    if Cfg.Mode() in [31, 32, 34] then begin
                        Rl.Get('C2');
                        Rl.Delete();
                    end;
                    if Cfg.Mode() = 33 then begin
                        Rl.Get('C2');
                        Rl.Description := 'changed';
                        Rl.Modify();
                    end;
                    P.GoToKey('C2');
                    if Cfg.Mode() = 35 then begin
                        Rl.Get('C2');
                        Rl.Delete();
                        P.GoToKey('C2');
                        P.OK().Invoke();
                    end else begin
                        ReadCaught(P, 'Description');
                        if Cfg.Mode() = 32 then
                            P.GoToKey('C2');
                        if Cfg.Mode() = 34 then
                            P.OK().Invoke();
                    end;
                end;
            36, 37:
                begin
                    P.GoToKey('C2');
                    if Cfg.Mode() = 36 then begin
                        ReadCaught(P, 'Description');
                        ReadCaught(P, 'Code');
                    end else begin
                        ReadCaught(P, 'Code');
                        ReadCaught(P, 'Description');
                    end;
                    P.OK().Invoke();
                end;
            41:
                begin
                    P.GoToKey('C2');
                    ReadCaught(P, 'Description');
                end;
            43:
                begin
                    P.GoToKey('C2');
                    ReadCaught(P, 'Code');
                    P.Close();
                end;
            44:
                begin
                    ReadCaught(P, 'Code');
                    P.OK().Invoke();
                end;
            45:
                begin
                    P.GoToKey('C1');
                    ReadCaught(P, 'Description');
                    P.Cancel().Invoke();
                end;
            46:
                begin
                    P.GoToKey('C1');
                    ReadCaught(P, 'Code');
                    P.Close();
                end;
            47:
                Cfg.Add('uncaught=' + P."Code".Value());
            48:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C9') then;
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            49:
                begin
                    P.GoToKey('C2');
                    if P.GoToKey('c2') then;
                    P.OK().Invoke();
                end;
            50:
                begin
                    P.GoToKey('C1');
                    P.GoToKey('C1');
                    P.OK().Invoke();
                end;
            51, 52, 53, 54:
                begin
                    P.GoToKey('C2');
                    P.GoToKey('C2');
                    case Cfg.Mode() of
                        51:
                            P.Close();
                        52:
                            P.Cancel().Invoke();
                        53:
                            Error('NB handler error');
                    end;
                end;
            56:
                begin
                    P.GoToKey('C1');
                    P.GoToKey('C1');
                    Error('NB handler error');
                end;
            57:
                begin
                    P.GoToKey('C1');
                    P.GoToKey('C1');
                end;
            62:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.Close();
                end;
            63:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.Cancel().Invoke();
                end;
            64:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C9') then;
                    P.Close();
                end;
            65:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C9') then;
                    P.Cancel().Invoke();
                end;
            66:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.OK().Invoke();
                end;
            67:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C1') then;
                    P.Close();
                end;
            68:
                begin
                    P.GoToKey('C2');
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
            70:
                begin
                    if P.GoToKey('C1') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            71:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            72:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    Cfg.Add('uncaught=' + P."Code".Value());
                end;
            73:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    Cfg.Add('uncaught=' + P.Description.Value());
                end;
            74:
                begin
                    if P.GoToKey('C2') then;
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                    Error('NB handler error');
                end;
            75:
                begin
                    if P.GoToKey('C2') then;
                    Rl.Get('C2');
                    Rl.Delete();
                    if P.GoToKey('C2') then;
                end;
            76:
                begin
                    if P.GoToKey('C2') then;
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                    Error('NB handler error');
                end;
            77:
                begin
                    if P.GoToKey('C2') then;
                    if P.GoToKey('C2') then;
                    Error('NB handler error');
                end;
            78:
                begin
                    if P.GoToKey('C2') then;
                    Cfg.Add('second=' + Format(P.GoToKey('C2')));
                    P.OK().Invoke();
                end;
            79:
                begin
                    if P.GoToKey('C2') then;
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    Cfg.Add('second=' + Format(P.GoToKey('C2')));
                    P.OK().Invoke();
                end;
            80:
                begin
                    if P.GoToKey('C2') then;
                    Rl.Get('C2');
                    Rl.Delete();
                    Cfg.Add('second=' + Format(P.GoToKey('C2')));
                    P.OK().Invoke();
                end;
            81:
                begin
                    if P.GoToKey('C2') then;
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    if P.GoToKey('C2') then;
                end;
            55:
                begin
                    if P.GoToKey('C9') then;
                    if P.GoToKey('C9') then;
                    P.Close();
                end;
            42:
                begin
                    P.GoToKey('C1');
                    ReadCaught(P, 'Description');
                end;
        end;
    end;

    procedure ModalN(var P: TestPage "NB7 Codes N")
    var
        Rl: Record "NB7 Code N";
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('C2');
            10:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
            11:
                begin
                    P.GoToKey('C2');
                    P.Cancel().Invoke();
                end;
            12:
                begin
                    P.GoToKey('C2');
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            20:
                begin
                    Rl.Get('C2');
                    Rl.Description := 'changed';
                    Rl.Modify();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            21:
                begin
                    Rl.Get('C2');
                    Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            22:
                begin
                    Rl."Code" := 'C15';
                    Rl.Insert();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
            23:
                begin
                    Rl.Get('C1');
                    Rl.Delete();
                    P.GoToKey('C2');
                    P.OK().Invoke();
                end;
        end;
    end;
}

table 53105 "NB7 Code S"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB7 Codes S";
    DrillDownPageId = "NB7 Codes S";

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 53106 "NB7 Row S"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Ref; Code[10]) { TableRelation = "NB7 Code S"; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

// The plain lookup page with the control names swapped: the control Alpha shows the field Code, the control Code shows the Description.
page 53118 "NB7 Codes S"
{
    PageType = List;
    SourceTable = "NB7 Code S";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Alpha; Rec."Code") { ApplicationArea = All; }
                field("Code"; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Cfg: Codeunit "NB7 Cfg";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Query('codes', CloseAction));
    end;

    trigger OnClosePage()
    begin
        Cfg.Closed('codes');
    end;
}

page 53119 "NB7 List S"
{
    PageType = List;
    SourceTable = "NB7 Row S";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Ref; Rec.Ref) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 53098 "NB7 Help S"
{
    var
        Cfg: Codeunit "NB7 Cfg";

    [TryFunction]
    local procedure TryAlpha(var P: TestPage "NB7 Codes S"; var Result: Text)
    begin
        Result := P.Alpha.Value();
    end;

    [TryFunction]
    local procedure TryCode(var P: TestPage "NB7 Codes S"; var Result: Text)
    begin
        Result := P."Code".Value();
    end;

    procedure ModalS(var P: TestPage "NB7 Codes S")
    var
        Current: Text;
        Ok: Boolean;
    begin
        P.GoToKey('C2');
        if Cfg.Mode() = 60 then
            Ok := TryAlpha(P, Current)
        else
            Ok := TryCode(P, Current);
        if Ok then
            Cfg.Add('read=' + Current)
        else begin
            Cfg.Add('read ' + GetLastErrorCode());
            ClearLastError();
        end;
        P.OK().Invoke();
    end;

    /// The lookup from the List "NB7 List S" over the swapped plain page: mode 60 reads the control Alpha (it shows the field Code),
    /// mode 61 the control Code (it shows the Description), after GoToKey C2, then OK.
    procedure RunSwap(Mode: Integer): Text
    var
        Row: Record "NB7 Row S";
        CodeS: Record "NB7 Code S";
        L: TestPage "NB7 List S";
        Result: Text;
    begin
        Row.DeleteAll();
        CodeS.DeleteAll();
        CodeS."Code" := 'C1';
        CodeS.Insert();
        CodeS."Code" := 'C2';
        CodeS.Insert();
        Row."Code" := 'R1';
        Row.Insert();
        Commit();
        Cfg.Set('none', 'codes', Mode);
        L.OpenEdit();
        L.First();
        L.Ref.Lookup();
        Result := 'value=' + L.Ref.Value() + ' ' + Cfg.Take();
        L.Close();
        exit(Result);
    end;
}
