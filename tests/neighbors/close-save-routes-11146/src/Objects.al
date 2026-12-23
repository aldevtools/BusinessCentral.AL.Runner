table 50101 "MC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    trigger OnInsert()
    var
        Log: Codeunit "MC Log";
        Other: Record "MC Other";
    begin
        Log.Add('ti');
        if (Rec.Name = 'BAD') or (Rec."Code" = 'BAD') then
            case Log.Res() of
                'DLG':
                    Error('Refused %1', Rec."Code");
                'EMPTY':
                    Error('');
                'TF':
                    Rec.TestField(Note);
                'EXISTS':
                    begin
                        Other."Code" := 'X';
                        Other.Insert();
                    end;
            end;
    end;

    trigger OnModify()
    var
        Log: Codeunit "MC Log";
        Other: Record "MC Other";
    begin
        Log.Add('tm');
        if (Rec.Name = 'BAD') or (Rec."Code" = 'BAD') then
            case Log.Res() of
                'DLG':
                    Error('Refused %1', Rec."Code");
                'EMPTY':
                    Error('');
                'TF':
                    Rec.TestField(Note);
                'EXISTS':
                    begin
                        Other."Code" := 'X';
                        Other.Insert();
                    end;
            end;
    end;
}

table 50104 "MC TmpRow"
{
    TableType = Temporary;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    trigger OnInsert()
    var
        Log: Codeunit "MC Log";
        Other: Record "MC Other";
    begin
        Log.Add('ti');
        if (Rec.Name = 'BAD') or (Rec."Code" = 'BAD') then
            case Log.Res() of
                'DLG':
                    Error('Refused %1', Rec."Code");
                'EMPTY':
                    Error('');
                'TF':
                    Rec.TestField(Note);
                'EXISTS':
                    begin
                        Other."Code" := 'X';
                        Other.Insert();
                    end;
            end;
    end;

    trigger OnModify()
    var
        Log: Codeunit "MC Log";
        Other: Record "MC Other";
    begin
        Log.Add('tm');
        if (Rec.Name = 'BAD') or (Rec."Code" = 'BAD') then
            case Log.Res() of
                'DLG':
                    Error('Refused %1', Rec."Code");
                'EMPTY':
                    Error('');
                'TF':
                    Rec.TestField(Note);
                'EXISTS':
                    begin
                        Other."Code" := 'X';
                        Other.Insert();
                    end;
            end;
    end;
}

table 50102 "MC Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 50100 "MC Log"
{
    SingleInstance = true;

    var
        TempS: Record "MC Row" temporary;
        TempT: Record "MC TmpRow";
        Events: Text;
        Notes: Text;
        ResMode: Text;

    procedure Reset(NewRes: Text)
    begin
        Events := '';
        Notes := '';
        ResMode := NewRes;
        TempS.Reset();
        TempS.DeleteAll();
        TempT.Reset();
        TempT.DeleteAll();
    end;

    procedure Res(): Text
    begin
        exit(ResMode);
    end;

    procedure Add(Entry: Text)
    begin
        Events += Entry + ' ';
    end;

    procedure Take() Taken: Text
    begin
        Taken := DelChr(Events, '>', ' ');
        Events := '';
    end;

    procedure Note(Entry: Text)
    begin
        Notes += Entry + '|';
    end;

    procedure AllNotes(): Text
    begin
        exit(Notes);
    end;

    procedure KeepS(var Source: Record "MC Row" temporary)
    begin
        TempS.Copy(Source, true);
        TempS.Reset();
    end;

    procedure KeepT(var Source: Record "MC TmpRow")
    begin
        TempT.Copy(Source, true);
        TempT.Reset();
    end;

    procedure Rows(Src: Text) Result: Text
    var
        Row: Record "MC Row";
        S: Record "MC Row" temporary;
        T: Record "MC TmpRow";
    begin
        case Src of
            'N':
                if Row.FindSet() then
                    repeat
                        Result += Row."Code" + '=' + Row.Name + ';';
                    until Row.Next() = 0;
            'S':
                begin
                    S.Copy(TempS, true);
                    S.Reset();
                    if S.FindSet() then
                        repeat
                            Result += S."Code" + '=' + S.Name + ';';
                        until S.Next() = 0;
                end;
            'T':
                begin
                    T.Copy(TempT, true);
                    T.Reset();
                    if T.FindSet() then
                        repeat
                            Result += T."Code" + '=' + T.Name + ';';
                        until T.Next() = 0;
                end;
        end;
    end;

    procedure Err() Result: Text
    begin
        if GetLastErrorText() = 'NOERR' then
            Result := 'none'
        else
            Result := GetLastErrorCode() + ':' + CopyStr(GetLastErrorText(), 1, 110);
        ClearLastError();
    end;
}

page 50103 "MC Sub"
{
    PageType = ListPart;
    SourceTable = "MC Other";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('part-qc');
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('part-cp');
    end;
}

page 50120 "MC Api N"
{
    PageType = API;
    SourceTable = "MC Row";
    ApplicationArea = All;
    APIPublisher = 'mcprobe';
    APIGroup = 'mcprobe';
    APIVersion = 'v1.0';
    EntityName = 'mcRowApiN';
    EntitySetName = 'mcRowsApiN';
    ODataKeyFields = SystemId;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50121 "MC Api S"
{
    PageType = API;
    SourceTable = "MC Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    APIPublisher = 'mcprobe';
    APIGroup = 'mcprobe';
    APIVersion = 'v1.0';
    EntityName = 'mcRowApiS';
    EntitySetName = 'mcRowsApiS';
    ODataKeyFields = SystemId;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepS(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50122 "MC Api T"
{
    PageType = API;
    SourceTable = "MC TmpRow";
    ApplicationArea = All;
    APIPublisher = 'mcprobe';
    APIGroup = 'mcprobe';
    APIVersion = 'v1.0';
    EntityName = 'mcRowApiT';
    EntitySetName = 'mcRowsApiT';
    ODataKeyFields = SystemId;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepT(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50123 "MC Card N"
{
    PageType = Card;
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50124 "MC Card S"
{
    PageType = Card;
    SourceTable = "MC Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepS(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50125 "MC Card T"
{
    PageType = Card;
    SourceTable = "MC TmpRow";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepT(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50126 "MC Dlg N"
{
    PageType = ConfirmationDialog;
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50127 "MC Dlg S"
{
    PageType = ConfirmationDialog;
    SourceTable = "MC Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepS(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50128 "MC Dlg T"
{
    PageType = ConfirmationDialog;
    SourceTable = "MC TmpRow";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepT(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50129 "MC List N"
{
    PageType = List;
    SourceTable = "MC Row";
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
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50130 "MC List S"
{
    PageType = List;
    SourceTable = "MC Row";
    SourceTableTemporary = true;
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
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepS(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50131 "MC List T"
{
    PageType = List;
    SourceTable = "MC TmpRow";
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
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepT(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50132 "MC None N"
{
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50133 "MC PartHidden N"
{
    PageType = Card;
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
            part(Sub; "MC Sub") { ApplicationArea = All; Visible = false; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50134 "MC PartShown N"
{
    PageType = Card;
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
            part(Sub; "MC Sub") { ApplicationArea = All; Visible = true; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50135 "MC Prompt S"
{
    PageType = PromptDialog;
    SourceTable = "MC Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    Extensible = false;

    layout
    {
        area(Prompt)
        {
            field(Ask; Rec.Note) { ApplicationArea = All; }
        }
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                
            }
        }
    }

    actions
    {
        area(PromptGuide)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
        Rec."Code" := 'R1';
        Rec.Name := 'start';
        Rec.Insert(false);
        Rec.FindFirst();
        Log.KeepS(Rec);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50136 "MC Std N"
{
    PageType = StandardDialog;
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoClose)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50137 "MC ConfigDlg N"
{
    PageType = ConfigurationDialog;
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;
    Extensible = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}

page 50138 "MC Headline N"
{
    PageType = HeadlinePart;
    SourceTable = "MC Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "MC Log";
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pi');
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pm');
        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('pd');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "MC Log";
    begin
        Log.Add('cp');
    end;
}
