// Neighbors of al-runner issue 10481: the Which of an open's first OnFindRecord when OnOpenPage left Rec on the first row.
// The measured shape (corpus PR 2044) is a List or an unlinked ListPart in a plain Card, over a temporary source, unextended,
// with OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord. Each other page here changes one of those facts.

table 79600 "NB OFR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; RowCount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB OFR Row");
        }
        field(4; NoFilter; Code[10]) { FieldClass = FlowFilter; }
        // Always 0: no row has this key (review round 11, a CalcFields that leaves the stored value).
        field(5; NoneCount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB OFR Row" where("No." = const('ZZZ')));
        }
        // Review round 13 (H5): the FlowFilter type corpus PR 2156 measures (Date), and a FlowField of another type and
        // formula (Boolean, exist) than its Integer count.
        field(6; "Date Filter"; Date) { FieldClass = FlowFilter; }
        field(7; HasRows; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("NB OFR Row");
        }
        // Review round 14 (H4): a count of the kind corpus PR 2156 measures, of another table tied to the primary key; that
        // table keyed as the cells' (review round 16, H1: a Code[10] and an Integer field).
        field(8; Lines; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB OFR Line" where("Row No." = field("No.")));
        }
        // Review round 15 (H3): the same count with a Text target column (Name) instead of the key's Code one.
        field(9; LinesByName; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB OFR Line" where(Name = field("No.")));
        }
        // Review round 16 (H1): the same count of a table keyed by the Code[10] field alone, not measured.
        field(10; LinesOneKey; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB OFR Row Two" where("No." = field("No.")));
        }
        // Review round 19 (HIGH 3): the count over a Code[10] column outside the counted table's key, which only corpus PR
        // 2249 measures.
        field(11; LinesAlt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB OFR Line" where("Alt No." = field("No.")));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

codeunit 79601 "NB OFR Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        FirstRowId: Guid;
        Flag: Text;
        SharedRows: Record "NB OFR Row" temporary;
        Later: Option Plain,DbWrite,Update,Commit,Message,NumberSequence,SharedInsert;
        Mode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn;

    procedure SetMode(NewMode: Option FirstRow,SecondRow,Filtered,OtherKey,GetFirst,FilteredByName,OneRowNoFind,OneRowFindFirst,ReverseNoFind,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared,AssignNo,InitOnly,FieldDescending,KeyDescending,CopyNoShare,AssignFlowField,AssignFlowFilter,AssignSystemId,StaleRowVersion,AssignRowVersion,CopyNoShareAssignVersion,CopyNoShareSourceAssigned,CopyNoShareSourceStale,CopyNoShareSourceStoredVersion,CopyNoShareOwnModified,CopyNoShareReassign,CopyNoShareReadAssign,CopyNoShareAssignBack,CopyNoShareValidate,CopyNoShareCalcFields,AssignTwoFields,AssignName,AssignCodeFlowFilter,AssignExistFlowField,AssignUnfilteredCount,AssignCountOtherColumn,AssignCountOneFieldKey,CalcCountOneFieldKey,CalcCountTwoLines,AssignCountAltColumn)
    begin
        Mode := NewMode;
    end;

    procedure Clear()
    begin
        Entries := '';
        Flag := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Entries);
    end;

    // The first entry of the log: the Which of the open's first OnFindRecord.
    procedure FirstFind(): Text
    begin
        if Entries = '' then
            exit('');
        exit(CopyStr(Entries, 1, StrPos(Entries, ';') - 1));
    end;

    // The modes after FilteredByName fill the rows their own way: one row (Rec on it by Insert, or by FindFirst after it),
    // or R3, R2, R1 inserted in that order (Rec on R1, the first row, by Insert alone).
    procedure Fill(var Row: Record "NB OFR Row")
    var
        Buffer: Record "NB OFR Row" temporary;
        Shared: Record "NB OFR Row" temporary;
    begin
        if Row.IsTemporary() then
            SharedRows.Copy(Row, true);
        if Mode = Mode::CopyShared then begin
            InsertRows(Buffer);
            Buffer.FindFirst();
            Row.Copy(Buffer, true);
            exit;
        end;
        // Rec's own store holds R1, R2, R3; a temporary Buffer with rows of its own is copied without sharing.
        if Mode in [Mode::CopyNoShare, Mode::CopyNoShareAssignVersion, Mode::CopyNoShareSourceAssigned,
            Mode::CopyNoShareSourceStale, Mode::CopyNoShareSourceStoredVersion, Mode::CopyNoShareOwnModified, Mode::CopyNoShareReassign,
            Mode::CopyNoShareReadAssign, Mode::CopyNoShareAssignBack, Mode::CopyNoShareValidate, Mode::CopyNoShareCalcFields]
        then begin
            InsertRows(Row);
            InsertRows(Buffer);
            Buffer.FindFirst();
            // Review round 9: the source's version assigned, or the source gone stale, before the Copy (not measured).
            if Mode = Mode::CopyNoShareSourceAssigned then
                Buffer.SystemRowVersion := Buffer.SystemRowVersion + 1000;
            // The source's version assigned and stored before the Copy (not measured: #2141 :778 copies version 0).
            if Mode = Mode::CopyNoShareSourceStoredVersion then begin
                Buffer.SystemRowVersion := 1000;
                Buffer.Modify();
                Buffer.FindFirst();
            end;
            if Mode = Mode::CopyNoShareSourceStale then begin
                Shared.Copy(Buffer, true);
                Shared.FindFirst();
                Shared.Modify();
            end;
            Row.Copy(Buffer, false);
            // Review round 8: the version the Copy brought in, then assigned (not measured).
            if Mode = Mode::CopyNoShareAssignVersion then
                Row.SystemRowVersion := Row.SystemRowVersion + 1000;
            // Review round 9: R1 of Rec's own store modified after the Copy, or Rec read and then assigned the source.
            if Mode = Mode::CopyNoShareOwnModified then begin
                Shared.Copy(Row, true);
                Shared.FindFirst();
                Shared.Modify();
            end;
            if Mode = Mode::CopyNoShareReassign then begin
                Row.FindFirst();
                Row := Buffer;
            end;
            // Review round 10: Rec read after the Copy, then the copied version assigned back (not measured); or the
            // version assigned away and back with no read (not measured either).
            if Mode = Mode::CopyNoShareReadAssign then begin
                Row.FindFirst();
                Row.SystemRowVersion := Buffer.SystemRowVersion;
            end;
            if Mode = Mode::CopyNoShareAssignBack then begin
                Row.SystemRowVersion := Buffer.SystemRowVersion + 1000;
                Row.SystemRowVersion := Buffer.SystemRowVersion;
            end;
            // Review round 11: a Validate with no value, or a CalcFields that leaves the stored value, after the Copy
            // (not measured).
            if Mode = Mode::CopyNoShareValidate then
                Row.Validate(Name);
            if Mode = Mode::CopyNoShareCalcFields then
                Row.CalcFields(NoneCount);
            exit;
        end;
        case Mode of
            Mode::OneRowNoFind:
                Insert(Row, 'R1', 'charlie');
            Mode::OneRowFindFirst:
                begin
                    Insert(Row, 'R1', 'charlie');
                    Row.FindFirst();
                end;
            Mode::ReverseNoFind, Mode::ReverseFindEq:
                begin
                    Insert(Row, 'R3', 'bravo');
                    Insert(Row, 'R2', 'alpha');
                    Insert(Row, 'R1', 'charlie');
                    if Mode = Mode::ReverseFindEq then
                        Row.Find('=');
                end;
            else begin
                InsertRows(Row);
                Position(Row);
            end;
        end;
    end;

    procedure InsertRows(var Row: Record "NB OFR Row")
    begin
        Insert(Row, 'R1', 'charlie');
        Insert(Row, 'R2', 'alpha');
        Insert(Row, 'R3', 'bravo');
    end;

    procedure Position(var Row: Record "NB OFR Row")
    var
        DbBuffer: Record "NB OFR Row";
        Shared: Record "NB OFR Row" temporary;
    begin
        case Mode of
            // Over the database table (79604): another record variable reads R1, then Rec is copied from it without sharing.
            Mode::CopyNoShare:
                begin
                    DbBuffer.FindFirst();
                    Row.Copy(DbBuffer, false);
                end;
            Mode::FirstRow:
                Row.FindFirst();
            Mode::SecondRow:
                Row.Get('R2');
            Mode::Filtered:
                begin
                    Row.SetRange("No.", 'R2', 'R3');
                    Row.FindFirst();
                end;
            Mode::OtherKey:
                begin
                    Row.SetCurrentKey(Name);
                    Row.FindFirst();
                end;
            Mode::GetFirst:
                Row.Get('R1');
            Mode::FilteredByName:
                begin
                    Row.SetRange(Name, 'alpha', 'bravo');
                    Row.FindFirst();
                end;
            Mode::FindMinus:
                Row.Find('-');
            Mode::FindSetFirst:
                Row.FindSet();
            Mode::LastBack:
                begin
                    Row.FindLast();
                    Row.Next(-1);
                    Row.Next(-1);
                end;
            Mode::BySystemId:
                Row.GetBySystemId(FirstRowId);
            // The view descending, by its key field or as a whole, with Rec left on R3 (its first row) by Insert.
            Mode::FieldDescending:
                Row.SetAscending("No.", false);
            Mode::KeyDescending:
                Row.Ascending(false);
            // R1's primary key assigned with no read: Rec's buffer is not the stored row (Name stays blank).
            Mode::AssignNo:
                begin
                    Row.Init();
                    Row."No." := 'R1';
                end;
            // Review round 5 (H1): Rec read on R1, then a value that is not stored, or a system field, assigned in its buffer.
            Mode::AssignFlowField:
                begin
                    Row.FindFirst();
                    Row.Lines := 7;
                end;
            // Review round 14 (H4): a count of another formula (Rec's own table, no condition) than the measured one.
            Mode::AssignUnfilteredCount:
                begin
                    Row.FindFirst();
                    Row.RowCount := 5;
                end;
            Mode::AssignCountAltColumn:
                begin
                    Row.FindFirst();
                    Row.LinesAlt := 7;
                end;
            Mode::AssignCountOtherColumn:
                begin
                    Row.FindFirst();
                    Row.LinesByName := 7;
                end;
            // Review round 16 (H1): the count of a table keyed by one field, assigned or calculated, and the measured count
            // calculated with two rows (corpus PR 2156 List_OpenView_FirstRowCalcFields).
            Mode::AssignCountOneFieldKey:
                begin
                    Row.FindFirst();
                    Row.LinesOneKey := 7;
                end;
            Mode::CalcCountOneFieldKey:
                begin
                    Row.FindFirst();
                    Row.CalcFields(LinesOneKey);
                end;
            Mode::CalcCountTwoLines:
                begin
                    Row.FindFirst();
                    Row.CalcFields(Lines);
                end;
            Mode::AssignFlowFilter:
                begin
                    Row.FindFirst();
                    Row."Date Filter" := DMY2Date(1, 1, 2030);
                end;
            // Review round 13 (H5): a FlowFilter of another type (Code) than the measured Date one, a FlowField of another
            // type and formula (Boolean, exist) than the measured Integer count: main's `=><`.
            Mode::AssignCodeFlowFilter:
                begin
                    Row.FindFirst();
                    Row.NoFilter := 'R2';
                end;
            Mode::AssignExistFlowField:
                begin
                    Row.FindFirst();
                    Row.HasRows := true;
                end;
            Mode::AssignSystemId:
                begin
                    Row.FindFirst();
                    Row.SystemId := CreateGuid();
                end;
            // Corpus PR 2156 measures one field of those kinds assigned; two of them, or a field of the table, are not.
            Mode::AssignTwoFields:
                begin
                    Row.FindFirst();
                    Row.RowCount := 5;
                    Row.SystemId := CreateGuid();
                end;
            Mode::AssignName:
                begin
                    Row.FindFirst();
                    Row.Name := 'zulu';
                end;
            // Review round 6 (H1), on the temporary List: Rec read on R1, then R1 modified through a record that shares Rec's
            // store, which changes no row version; or that field assigned.
            Mode::StaleRowVersion:
                begin
                    Row.FindFirst();
                    Shared.Copy(Row, true);
                    Shared.FindFirst();
                    Shared.Modify();
                end;
            Mode::AssignRowVersion:
                begin
                    Row.FindFirst();
                    Row.SystemRowVersion := Row.SystemRowVersion + 1000;
                end;
        end;
    end;

    // Review round 15 (H1): the AddFlag of corpus PR 2156, beside the SetFlag of 2141.
    procedure AddFlag(Letter: Text)
    begin
        Flag += Letter;
    end;

    // Shared state a later part's code writes before the first part's fill (79622, 79624).
    procedure SetFlag(NewFlag: Text)
    begin
        Flag := NewFlag;
    end;

    procedure GetFlag(): Text
    begin
        exit(Flag);
    end;

    // What the OnOpenPage of the later part 79638 does after inserting its own row; Clear keeps it.
    procedure SetLater(NewLater: Option Plain,DbWrite,Update,Commit,Message,NumberSequence,SharedInsert)
    begin
        Later := NewLater;
    end;

    procedure LaterIs(Which: Option Plain,DbWrite,Update,Commit,Message,NumberSequence,SharedInsert): Boolean
    begin
        exit(Later = Which);
    end;

    // A row inserted after the first row of the first part, through the record its Fill shared (review round 7, H2).
    procedure InsertShared()
    begin
        SharedRows.Init();
        SharedRows."No." := 'R25';
        SharedRows.Insert();
    end;

    // The OnOpenPage of 79615 finds again, except in mode InitOnly.
    procedure FindsInOpen(): Boolean
    begin
        exit(Mode <> Mode::InitOnly);
    end;

    local procedure Insert(var Row: Record "NB OFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
        if No = 'R1' then
            FirstRowId := Row.SystemId;
    end;

    procedure Find(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        if Flag <> '' then
            Add('F:' + Which + '=' + Format(Found) + '@' + Flag)
        else
            Add('F:' + Which + '=' + Format(Found));
    end;

    procedure Next(var Row: Record "NB OFR Row"; Steps: Integer) Moved: Integer
    begin
        Moved := Row.Next(Steps);
        Add('N:' + Format(Steps) + '=' + Format(Moved));
    end;

    // Review round 17: OnFindRecord bodies of other classes, one page each (the pages after "NB OFR Auto R4 Host").
    // Answers false to `=>` without a find (corpus PR 2249's false-answer body), finds with any other Which.
    procedure FindMissForward(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        if Which <> '=>' then
            Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Review round 18 (HIGH 1): finds with the Which, then answers false to `=>`.
    procedure FindThenMiss(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        if Which = '=>' then
            Found := false;
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Finds with a Which no cell runs.
    procedure FindMinusForward(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        if Which = '=>' then
            Found := Row.Find('-')
        else
            Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Finds with the Which, then the last row, then answers false to `=>`.
    procedure FindTwiceThenMiss(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        if Which = '=>' then begin
            Row.FindLast();
            Found := false;
        end;
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Answers true without a find: Rec stays where OnOpenPage left it.
    procedure FindIgnoring(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := true;
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Sets a filter on Rec before its find.
    procedure FindFilterFirst(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Row.SetFilter("No.", '<>%1', 'ZZZ');
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Finds with a fixed Which, whatever it is asked.
    procedure FindFixedLast(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find('+');
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Finds with the Which, then a procedure moves Rec on.
    procedure FindThenMove(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Row.Find(Which);
        MoveOn(Row);
        Add('F:' + Which + '=' + Format(Found));
    end;

    local procedure MoveOn(var Row: Record "NB OFR Row")
    begin
        Row.Next();
    end;

    // Review round 19 (HIGH 1): answers `=>` with a comparison of the count, a value no cell answers with.
    procedure FindByLines(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        if Which = '=>' then
            Found := Row.Lines > 0
        else
            Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Review round 19 (HIGH 3): answers `=>` by reading the last row (corpus PR 2249's last-row body), finds with any other
    // Which.
    procedure FindLastForward(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        if Which = '=>' then
            Found := Row.FindLast()
        else
            Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Review round 19 (HIGH 2): reads the Date FlowFilter, then finds with the Which.
    procedure FindReadingDateFilter(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    var
        Seen: Date;
    begin
        Seen := Row."Date Filter";
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
        Add('D:' + Format(Seen));
    end;

    // Review round 20 (HIGH 1): sets the WorkDate only when asked `=>`; no cell measures a session write there.
    procedure FindSettingWorkDate(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        if Which = '=>' then
            WorkDate(20300102D);
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Review round 20 (HIGH 1): reads the WorkDate, which changes nothing.
    procedure FindReadingWorkDate(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    var
        Today: Date;
    begin
        Today := WorkDate();
        Found := Row.Find(Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    // Review round 19 (HIGH 4): finds with the Which nine procedures deep.
    procedure FindDeep(var Row: Record "NB OFR Row"; Which: Text) Found: Boolean
    begin
        Found := Hop1(Row, Which);
        Add('F:' + Which + '=' + Format(Found));
    end;

    local procedure Hop1(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Hop2(Row, Which));
    end;

    local procedure Hop2(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Hop3(Row, Which));
    end;

    local procedure Hop3(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Hop4(Row, Which));
    end;

    local procedure Hop4(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Hop5(Row, Which));
    end;

    local procedure Hop5(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Hop6(Row, Which));
    end;

    local procedure Hop6(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Hop7(Row, Which));
    end;

    local procedure Hop7(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Hop8(Row, Which));
    end;

    local procedure Hop8(var Row: Record "NB OFR Row"; Which: Text): Boolean
    begin
        exit(Row.Find(Which));
    end;
}

page 79602 "NB OFR List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The measured List without OnNextRecord.
page 79603 "NB OFR List NoNext"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The measured List over a database table: the test inserts the rows.
page 79604 "NB OFR Real List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Position(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The measured List with a page extension.
page 79605 "NB OFR Extended List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

pageextension 79606 "NB OFR Extended List Ext" extends "NB OFR Extended List"
{
    layout
    {
        addlast(Rows)
        {
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 79607 "NB OFR Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    // Called by the hosts' OnAfterGetRecord (79613): Rec onto row No, logged as M:<No>=<found>.
    procedure MoveTo(No: Code[10])
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('M:' + No + '=' + Format(Rec.Get(No)));
    end;

    // Called by the hosts' OnAfterGetRecord (79614), logged as U.
    procedure UpdatePart()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;
}

page 79608 "NB OFR Card Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79609 "NB OFR Doc Host"
{
    PageType = Document;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79610 "NB OFR Linked Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; SubPageLink = "No." = filter('R1..R3'); }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The measured Card host without a trigger and without a row.
page 79611 "NB OFR NoRow Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }
}

// The measured Card host with an empty OnAfterGetRecord (corpus PR 2072 HostEmptyAfterGetRecord_OpenView_PartFirstRow).
page 79612 "NB OFR Agr Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// The measured Card host whose OnAfterGetRecord moves the part's Rec to R2.
page 79613 "NB OFR Moving Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.MoveTo('R2');
    end;
}

// The measured Card host whose OnAfterGetRecord asks the part's CurrPage.Update(false).
page 79614 "NB OFR Updating Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.UpdatePart();
    end;
}

// The measured List over a database table that moves Rec in OnInit (corpus PR 2072 RealListInit_*): the test inserts the rows.
page 79615 "NB OFR Real Init List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Rec.FindFirst();
        Log.Add('I:' + Rec."No.");
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('O');
        if Log.FindsInOpen() then
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The measured Card host with a field whose source expression asks the part's CurrPage.Update(false).
page 79616 "NB OFR Field Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            field(PartUpdate; AskPartUpdate()) { ApplicationArea = All; Caption = 'Part Update'; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    local procedure AskPartUpdate(): Text
    begin
        CurrPage.Lines.Page.UpdatePart();
        exit('U');
    end;
}

// The measured Card host with a second, unlinked part after the first (corpus PR 2072 HostTwoParts_OpenView_PartFirstRow).
page 79617 "NB OFR Two Parts Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The second part of 79617: unlinked, temporary, one row its OnOpenPage inserts, no log.
page 79618 "NB OFR Part B"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

// The measured List with one more trigger, OnAfterGetCurrRecord, which no cell has.
page 79619 "NB OFR CurrRec List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

// A later part like 79618, whose page extension adds an OnOpenPage that writes shared state.
page 79621 "NB OFR Part C"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

pageextension 79622 "NB OFR Part C Ext" extends "NB OFR Part C"
{
    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.SetFlag('B');
    end;
}

// The measured Card host with a later part whose page is extended (79621, 79622).
page 79623 "NB OFR Ext Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesC; "NB OFR Part C") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// A later part whose own OnOpenPage writes shared state (corpus PR 2141 HostTwoParts_OpenView_SecondPartWritesFlag).
page 79624 "NB OFR Part Flag"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Log.SetFlag('B');
    end;
}

page 79625 "NB OFR Flag Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesF; "NB OFR Part Flag") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The measured Card host with two later parts, which no cell has.
page 79626 "NB OFR Three Parts Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
            part(LinesB2; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 5 (H2, H3): later parts that differ from the measured second part (79618, 79621 and its extension 79622) in
// one fact each, all in the measured Card host. None is measured; each keeps main's `=><`.
page 79627 "NB OFR Card Part"
{
    PageType = CardPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

page 79628 "NB OFR Card Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(Later; "NB OFR Card Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 5 (H2, H3): later parts that differ from the measured second part (79618, 79621 and its extension 79622) in
// one fact each, all in the measured Card host. None is measured; each keeps main's `=><`.
page 79629 "NB OFR Db Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("No.");
    end;
}

page 79630 "NB OFR Db Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(Later; "NB OFR Db Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 5 (H2, H3): later parts that differ from the measured second part (79618, 79621 and its extension 79622) in
// one fact each, all in the measured Card host. None is measured; each keeps main's `=><`.
page 79631 "NB OFR Part D"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

pageextension 79632 "NB OFR Part D Ext" extends "NB OFR Part D"
{
    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.SetFlag('B');
    end;
}

pageextension 79633 "NB OFR Part D Ext 2" extends "NB OFR Part D"
{
    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.SetFlag('B');
    end;
}

page 79634 "NB OFR Two Ext Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(Later; "NB OFR Part D") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 5 (H2, H3): later parts that differ from the measured second part (79618, 79621 and its extension 79622) in
// one fact each, all in the measured Card host. None is measured; each keeps main's `=><`.
page 79635 "NB OFR Part E"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

pageextension 79636 "NB OFR Part E Ext" extends "NB OFR Part E"
{
    layout
    {
        addlast(Rows)
        {
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.SetFlag('B');
    end;
}

page 79637 "NB OFR Ctl Ext Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(Later; "NB OFR Part E") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review rounds 5 to 7 (H2, corpus PR 2156): the measured plain later part, whose OnOpenPage then, by the log's Later, does
// nothing more, writes a row of the database table, calls CurrPage.Update(false), commits, shows a message, takes a number of a
// NumberSequence, or inserts a row into the first part's rows through the record Fill shared. Its code is no measured body,
// whatever it runs: main's `=><` in every mode.
page 79638 "NB OFR Part Later"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
        DbRow: Record "NB OFR Row";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        if Log.LaterIs(1) then begin
            DbRow.SetRange("No.", 'D1');
            DbRow.DeleteAll();
            DbRow.Init();
            DbRow."No." := 'D1';
            DbRow.Insert();
        end;
        if Log.LaterIs(2) then
            CurrPage.Update(false);
        if Log.LaterIs(3) then
            Commit();
        if Log.LaterIs(4) then
            Message('later');
        if Log.LaterIs(5) then begin
            if not NumberSequence.Exists('NBOFR') then
                NumberSequence.Insert('NBOFR');
            NumberSequence.Next('NBOFR');
        end;
        if Log.LaterIs(6) then
            Log.InsertShared();
    end;
}

page 79639 "NB OFR Later Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesL; "NB OFR Part Later") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 5 (corpus PR 2156 RealPartHostTwoParts_OpenView_PlainLaterPart): the measured part over the database table
// (the test inserts the rows; OnOpenPage positions Rec), in the measured Card host. Not measured yet.
page 79640 "NB OFR Real Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Position(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79641 "NB OFR Real Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 6 (H3): the measured plain later part with its field and no repeater. Not measured: main's `=><`.
page 79642 "NB OFR Part No Repeater"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

page 79643 "NB OFR No Repeater Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesN; "NB OFR Part No Repeater") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Corpus PR 2156 :1339: a later part that inserts R4 into the database table "NB OFR Row" through a SingleInstance writer.
codeunit 79644 "NB OFR Writer"
{
    SingleInstance = true;

    procedure Insert(var Row: Record "NB OFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;
}

page 79645 "NB OFR Part R4"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Own: Record "NB OFR Row";
        Writer: Codeunit "NB OFR Writer";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Writer.Insert(Own, 'R4', 'delta');
    end;
}

// The R4 later part next to the first part over the database table (measured) and next to the temporary one (not).
page 79646 "NB OFR Real R4 Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesR4; "NB OFR Part R4") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

page 79647 "NB OFR R4 Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesR4; "NB OFR Part R4") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The SetFlag later part (corpus PR 2141 :857, next to a temporary first part) next to the first part over the database
// table: not measured.
page 79648 "NB OFR Real Flag Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesF; "NB OFR Part Flag") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 13 (H2): a second database table with the fields of 79600, and a writer of it.
table 79650 "NB OFR Row Two"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 79651 "NB OFR Writer Two"
{
    SingleInstance = true;

    procedure Insert(var Row: Record "NB OFR Row Two"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;
}

// Review round 13 (H2): the R4 later part writing a table other than the first part's (79650): not measured, main's `=><`.
page 79652 "NB OFR Part R4 Two"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Own: Record "NB OFR Row Two";
        Writer: Codeunit "NB OFR Writer Two";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Writer.Insert(Own, 'R4', 'delta');
    end;
}

// The first part over the database table 79600 and the later part that writes R4 into 79650.
page 79653 "NB OFR Real R4 Two Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesR4; "NB OFR Part R4 Two") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 13 (H1): the first part over the database table with an OnInit that writes R4 into its own table before its
// OnOpenPage: no cell has an OnInit on a part, main's `=><`.
page 79654 "NB OFR Real Init Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Own: Record "NB OFR Row";
        Writer: Codeunit "NB OFR Writer";
    begin
        Writer.Insert(Own, 'R4', 'delta');
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Position(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// The part of 79654 with the plain later part, as 2156 :1316 has it.
page 79655 "NB OFR Real Init Part Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Init Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 13 (H1): a host whose OnOpenPage also writes the database before its parts open: no cell has it, main's `=><`.
page 79656 "NB OFR Db Write Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Own: Record "NB OFR Row";
        Writer: Codeunit "NB OFR Writer";
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
        Writer.Insert(Own, 'R9', 'zulu');
    end;
}

// Review round 13 (H3): a SetFlag whose flag is a Code, not the Text of the cells, and a writer whose record is passed by
// value, not by var: not measured, main's `=><`.
codeunit 79657 "NB OFR Code Flag"
{
    SingleInstance = true;

    var
        Flag: Code[10];

    procedure SetFlag(NewFlag: Text)
    begin
        Flag := NewFlag;
    end;
}

// The SetFlag later part of 79624 with the Code flag of 79657.
page 79658 "NB OFR Part Code Flag"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        CodeFlag: Codeunit "NB OFR Code Flag";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        CodeFlag.SetFlag('B');
    end;
}

// The temporary first part and the later part of 79658.
page 79659 "NB OFR Code Flag Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesF; "NB OFR Part Code Flag") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

codeunit 79660 "NB OFR Value Writer"
{
    SingleInstance = true;

    procedure Insert(Row: Record "NB OFR Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;
}

// The R4 later part of 79645 with the by-value writer of 79660.
page 79661 "NB OFR Part R4 Value"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Own: Record "NB OFR Row";
        Writer: Codeunit "NB OFR Value Writer";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Writer.Insert(Own, 'R4', 'delta');
    end;
}

// The first part over the database table and the later part of 79661.
page 79662 "NB OFR Real R4 Value Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesR4; "NB OFR Part R4 Value") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 13 (H4): a later CardPart with the R4 body: the cells measure the CardPart with the plain body only, main's `=><`.
page 79663 "NB OFR Card Part R4"
{
    PageType = CardPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Own: Record "NB OFR Row";
        Writer: Codeunit "NB OFR Writer";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Writer.Insert(Own, 'R4', 'delta');
    end;
}

// The first part over the database table and the later CardPart of 79663.
page 79664 "NB OFR Real Card R4 Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesC; "NB OFR Card Part R4") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 13 (H4): the plain later part with a literal Visible = false: no cell sets it, main's `=><`.
page 79665 "NB OFR Hidden Later Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; Visible = false; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The first part over the database table with two later parts, and with none: a count, never a shape (review round 14, H2),
// so both are served as the one later part of 2156 :1316, `=>`.
page 79666 "NB OFR Real Two Later Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
            part(LinesC; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// A later CardPart and a later ListPart together, each a kind measured next to a temporary first part: served, `=>`.
page 79667 "NB OFR Mixed Later Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesC; "NB OFR Card Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The first part over the database table with no later part: served, `=>` (see 79666).
page 79668 "NB OFR Real Alone Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 13 (H4): a later ListPart over a database table with no code: measured over a table other than the first part's
// (2156 :1458 / :1720), not over the first part's own table: main's `=><` there.
page 79669 "NB OFR Db Same Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

// The first part over 79600 and the later part over 79600.
page 79670 "NB OFR Real Db Same Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Db Same Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The later ListPart over the database table 79650, with no code.
page 79671 "NB OFR Db Two Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row Two";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

// The temporary first part and the later part of 79671: measured (2156 :1458), `=>`.
page 79672 "NB OFR Db Two Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Db Two Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 13 (H4): a later ListPart over a temporary source with no code: every such cell has an OnOpenPage, main's `=><`.
page 79673 "NB OFR Part Empty"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

// The temporary first part and the later part of 79673.
page 79674 "NB OFR Empty Later Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part Empty") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 14 (H1): a host over a table whose insert event a subscriber answers by writing R4 into the first part's table:
// no cell has one, main's `=><`.
table 79675 "NB OFR Host Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 79676 "NB OFR Host Row Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB OFR Host Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure WriteR4(var Rec: Record "NB OFR Host Row"; RunTrigger: Boolean)
    var
        Own: Record "NB OFR Row";
        Writer: Codeunit "NB OFR Writer";
    begin
        Writer.Insert(Own, 'R4', 'delta');
    end;
}

page 79677 "NB OFR Subscribed Host"
{
    PageType = Card;
    SourceTable = "NB OFR Host Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 14 (H3): a host control bound to a FlowField, calculated as the host's row is shown: the cells bind a normal
// field, main's `=><`.
page 79678 "NB OFR Count Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            field(HostCount; Rec.RowCount) { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The plain later part with a control bound to a FlowField: main's `=><`.
page 79679 "NB OFR Part B Count"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(CountCtl; Rec.RowCount) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

page 79680 "NB OFR Count Later Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B Count") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 15 (H1): a later part whose one extension appends to the shared flag (corpus PR 2156 :1518 without the field);
// alone it is measured, beside the SetFlag later part (2141 :857) the two writes of one flag are not.
page 79681 "NB OFR Part Add"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
    end;
}

pageextension 79682 "NB OFR Part Add Ext" extends "NB OFR Part Add"
{
    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.AddFlag('a');
    end;
}

// The temporary first part and the later part of 79681: measured, `=>`.
page 79683 "NB OFR Add Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesA; "NB OFR Part Add") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// The SetFlag and the AddFlag later parts together: two writes of one flag, main's `=><`.
page 79684 "NB OFR Flag Add Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Part") { ApplicationArea = All; }
            part(LinesF; "NB OFR Part Flag") { ApplicationArea = All; }
            part(LinesA; "NB OFR Part Add") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 15 (H2): the first part over a table whose Name is a Code[30], not the Text[30] of the cells' table, and the R4
// later part writing it: not measured, main's `=><`.
table 79685 "NB OFR Code Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Code[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 79686 "NB OFR Code Writer"
{
    SingleInstance = true;

    procedure Insert(var Row: Record "NB OFR Code Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;
}

page 79687 "NB OFR Code Real Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Code Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79688 "NB OFR Part Code R4"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Own: Record "NB OFR Code Row";
        Writer: Codeunit "NB OFR Code Writer";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Writer.Insert(Own, 'R4', 'delta');
    end;
}

// The first part over 79685 and the R4 later part writing it.
page 79689 "NB OFR Code R4 Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Code Real Part") { ApplicationArea = All; }
            part(LinesR4; "NB OFR Part Code R4") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 15 (H2): a host over a table with an InitValue: the cells' tables declare none, main's `=><`.
table 79690 "NB OFR Init Host Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Note; Text[30]) { InitValue = 'x'; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The first part over the database table and the plain later part, in a host over 79690.
page 79691 "NB OFR Init Host"
{
    PageType = Card;
    SourceTable = "NB OFR Init Host Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Real Part") { ApplicationArea = All; }
            part(LinesB; "NB OFR Part B") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 16 (H1): the counted table of the count FlowFields, keyed as the cells' (LT OFX Other: a Code[10] and an Integer
// field), with a Text column for the count of another target column.
table 79692 "NB OFR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Row No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
        // Review round 19 (HIGH 3): a Code[10] column outside the key.
        field(4; "Alt No."; Code[10]) { }
    }
    keys
    {
        key(PK; "Row No.", "Line No.") { Clustered = true; }
    }
}

// Review round 16 (H2): the first part over the cells' table with an AutoIncrement field added, and the R4 later part writing
// it: the database Insert numbers the field, not measured, main's `=><`.
table 79693 "NB OFR Auto Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Sequence; Integer) { AutoIncrement = true; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 79694 "NB OFR Auto Writer"
{
    SingleInstance = true;

    procedure Insert(var Row: Record "NB OFR Auto Row"; No: Code[10]; RowName: Text[30])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := RowName;
        Row.Insert();
    end;
}

page 79695 "NB OFR Auto Real Part"
{
    PageType = ListPart;
    SourceTable = "NB OFR Auto Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79696 "NB OFR Part Auto R4"
{
    PageType = ListPart;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Own: Record "NB OFR Auto Row";
        Writer: Codeunit "NB OFR Auto Writer";
    begin
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Writer.Insert(Own, 'R4', 'delta');
    end;
}

// The first part over 79693 and the R4 later part writing it.
page 79697 "NB OFR Auto R4 Host"
{
    PageType = Card;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OFR Auto Real Part") { ApplicationArea = All; }
            part(LinesR4; "NB OFR Part Auto R4") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

// Review round 17: the measured List with OnFindRecord calling Log.FindMissForward.
page 79698 "NB OFR Miss List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindMissForward(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 17: the measured List with OnFindRecord calling Log.FindIgnoring.
page 79699 "NB OFR Ignoring List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindIgnoring(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 17: the measured List with OnFindRecord calling Log.FindFilterFirst.
page 79600 "NB OFR Filter List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindFilterFirst(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 17: the measured List with OnFindRecord calling Log.FindFixedLast.
page 79601 "NB OFR Fixed List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindFixedLast(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 17: the measured List with OnFindRecord calling Log.FindThenMove.
page 79644 "NB OFR Moving List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindThenMove(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 18: the measured List with OnFindRecord calling Log.FindThenMiss.
page 79650 "NB OFR Find Miss List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindThenMiss(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 19 (HIGH 1): the measured List with OnFindRecord calling Log.FindByLines.
page 79651 "NB OFR Lines List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindByLines(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 19 (HIGH 1): the measured List whose OnFindRecord answers `=>` with a page global Boolean.
page 79657 "NB OFR Global Answer List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Answer: Boolean;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        if Which = '=>' then begin
            Log.Add('F:=>=' + Format(Answer));
            exit(Answer);
        end;
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 19 (HIGH 2): the measured List with OnFindRecord calling Log.FindReadingDateFilter.
page 79660 "NB OFR Date Filter List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindReadingDateFilter(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 19 (HIGH 4): the measured List with OnFindRecord calling Log.FindDeep.
page 79675 "NB OFR Deep List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindDeep(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 19 (HIGH 3): the measured List with OnFindRecord calling Log.FindLastForward.
page 79685 "NB OFR Last List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindLastForward(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 20: the measured List whose OnFindRecord sets the WorkDate when asked `=>`.
page 79682 "NB OFR Set WorkDate List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindSettingWorkDate(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

// Review round 20: the measured List whose OnFindRecord only reads the WorkDate.
page 79686 "NB OFR Read WorkDate List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindReadingWorkDate(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79649 "NB OFR Real Miss List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Position(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindMissForward(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79800 "NB OFR Minus List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindMinusForward(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79801 "NB OFR Two Finds List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Fill(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindTwiceThenMiss(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}

page 79802 "NB OFR Real Date Filter List"
{
    PageType = List;
    SourceTable = "NB OFR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Position(Rec);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.FindReadingDateFilter(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB OFR Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB OFR Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}
