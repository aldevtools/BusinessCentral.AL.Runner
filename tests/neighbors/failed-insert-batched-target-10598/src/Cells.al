table 50700 "NFB Row"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Body; Text[30]) { }
    }
    keys { key(PK; Grp, "Line No.") { Clustered = true; } }
}

table 50701 "NFB Other"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Body; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

// The fields of "NFB Row" in another table.
table 50706 "NFB Twin"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Body; Text[30]) { }
    }
    keys { key(PK; Grp, "Line No.") { Clustered = true; } }
}

// A trigger that does what "Act" says, when "Act" starts with the trigger's name.
table 50705 "NFB Trig"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Act; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }

    trigger OnInsert()
    begin
        DoAct('insert');
    end;

    trigger OnModify()
    begin
        DoAct('modify');
    end;

    local procedure DoAct(TriggerName: Text)
    var
        Other: Record "NFB Other";
        Any: Record "NFB Trig";
    begin
        case Act of
            TriggerName + ' other':
                begin
                    Other.Code := 'W';
                    Other.Insert();
                end;
            TriggerName + ' row':
                begin
                    Any.Get('U');
                    Any.Act := 'changed';
                    Any.Modify();
                end;
            TriggerName + ' all':
                begin
                    Any.SetRange(Code, 'T');
                    Any.ModifyAll(Act, 'all');
                end;
            TriggerName + ' target':
                begin
                    Any.Get('T');
                    Any.Act := 'changed';
                    Any.Modify();
                end;
            TriggerName + ' delete':
                begin
                    Any.Get('T');
                    Any.Delete();
                end;
            TriggerName + ' replace':
                begin
                    Replace(true);
                    Any.Get('U');
                end;
            TriggerName + ' replace alone':
                begin
                    Replace(false);
                    Any.Get('U');
                end;
        end;
    end;

    // Deletes T and inserts a new T, and with Later a row after it in its batch.
    local procedure Replace(Later: Boolean)
    var
        Any: Record "NFB Trig";
    begin
        Any.Get('T');
        Any.Delete();
        Any.Init();
        Any.Code := 'T';
        Any.Act := 'replaced';
        Any.Insert();
        if Later then begin
            Any.Code := 'V';
            Any.Insert();
        end;
    end;
}

// A table whose fifth row can insert a sixth from its after-insert table extension trigger (Way = ext) or subscriber (Way = sub).
table 50709 "NFB Six"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Way; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

tableextension 50710 "NFB Six Ext" extends "NFB Six"
{
    trigger OnAfterInsert()
    var
        Cells: Codeunit "NFB Cells";
    begin
        if Rec.Way = 'ext' then
            Cells.InsertSixth();
    end;
}

codeunit 50711 "NFB Six Hears"
{
    [EventSubscriber(ObjectType::Table, Database::"NFB Six", 'OnAfterInsertEvent', '', false, false)]
    local procedure Hear(var Rec: Record "NFB Six")
    var
        Cells: Codeunit "NFB Cells";
    begin
        if Rec.Way = 'sub' then
            Cells.InsertSixth();
    end;
}

// A page background task's worker that reads the row W/1 of "NFB Row", with the parameter Lock by a locking read.
page 50708 "NFB Host"
{
    PageType = Card;
    SourceTable = "NFB Other";
    layout { area(Content) { field(CodeCtl; Rec.Code) { } } }
}

codeunit 50708 "NFB Worker"
{
    trigger OnRun()
    var
        Row: Record "NFB Row";
        Res: Dictionary of [Text, Text];
    begin
        if Page.GetBackgroundParameters().ContainsKey('Lock') then
            Row.ReadIsolation := IsolationLevel::UpdLock;
        Res.Add('Seen', Format(Row.Get('W', 1)));
        Page.SetBackgroundTaskResult(Res);
    end;
}

// The two platform Inserts of corpus PR 2331: an import and a page.
table 50707 "NFB Blob"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Data; Blob) { } }
    keys { key(PK; "Code") { } }
}

xmlport 50707 "NFB Import"
{
    Direction = Import;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NFB Row")
            {
                fieldelement(Grp; Row.Grp) { }
                fieldelement(LineNo; Row."Line No.") { }
            }
        }
    }
}

page 50707 "NFB Card"
{
    PageType = Card;
    SourceTable = "NFB Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(Grp; Rec.Grp) { ApplicationArea = All; }
            field("Line No."; Rec."Line No.") { ApplicationArea = All; }
        }
    }
}

codeunit 50702 "NFB Commit"
{
    trigger OnRun()
    begin
    end;
}

// The steps of a cell, from left to right, on rows 'Grp/Line No.'. S/1 is the source row, T/1 the target row.
codeunit 50703 "NFB Cells"
{
    var
        CompanyBId: Guid;

    // The answer of the last step, the Modify: 'written', 'raised short' or 'raised long'.
    procedure Answer(Sequence: Text) Result: Text
    var
        Row: Record "NFB Row";
        NewRow: Record "NFB Row";
        Stored: Record "NFB Row";
        Steps: List of [Text];
        Step: Text;
    begin
        foreach Step in Sequence.Split(' ') do
            Steps.Add(Step);
        Step := Steps.Get(Steps.Count());
        Steps.RemoveAt(Steps.Count());
        RunSteps(Steps, Row, NewRow);
        asserterror begin
            case Step of
                'modify':
                    NewRow.Modify(true);
                'modifyused':
                    if not NewRow.Modify(true) then
                        Error('not modified');
            end;
            Stored.Get('T', 1);
            if Stored.Body <> NewRow.Body then
                Error('not stored');
            Error('written');
        end;
        Result := GetLastErrorText();
        if Result.StartsWith('Sorry, we just updated') then
            Result := 'raised short';
        if Result.StartsWith('The changes to the') then
            Result := 'raised long';
        ClearLastError();
        Row.DeleteAll();
        if Steps.Contains('commit') or Steps.Contains('guardedrun') then
            Commit();
    end;

    procedure InsertSixth()
    var
        Row: Record "NFB Six";
    begin
        Row.Code := 'R6';
        Row.Insert();
    end;

    // Rows R1 to R5; R6 after them (seq), or from the after-insert table extension trigger (ext) or subscriber (sub) of R5. Then the
    // buffer of S fails on the row R<Target> and is modified.
    procedure SixthRow(Way: Text; Target: Integer) Result: Text
    var
        Src: Record "NFB Six";
        Row: Record "NFB Six";
        NewRow: Record "NFB Six";
        No: Integer;
    begin
        // A test that was refused before its end leaves its rows.
        Row.DeleteAll();
        Commit();
        Src.Code := 'S';
        Src.Insert();
        Commit();
        for No := 1 to 5 do begin
            Row.Init();
            Row.Code := 'R' + Format(No);
            if No = 5 then
                Row.Way := CopyStr(Way, 1, 30);
            Row.Insert(true);
        end;
        if Way = 'seq' then
            InsertSixth();
        Src.Get('S');
        NewRow := Src;
        NewRow.Code := 'R' + Format(Target);
        if NewRow.Insert() then
            Error('inserted');
        asserterror begin
            NewRow.Modify();
            Error('written');
        end;
        Result := GetLastErrorText();
        if Result.StartsWith('Sorry, we just updated') then
            Result := 'raised short';
        ClearLastError();
        Row.Reset();
        Row.DeleteAll();
        Commit();
    end;

    // What the worker sees of the waiting row W/1 after How: none, version (the variable), versionref (FieldRef.Value) or get (a Get
    // of the table, which sends the row). With " lock" the worker reads with a lock.
    procedure WorkerSees(How: Text): Text
    var
        Row: Record "NFB Row";
        Other: Record "NFB Row";
        Host: TestPage "NFB Host";
        Params: Dictionary of [Text, Text];
        Res: Dictionary of [Text, Text];
        Ref: RecordRef;
        Version: BigInteger;
    begin
        // A test that was refused before its end leaves its rows.
        Other.DeleteAll();
        Commit();
        Host.OpenView();
        Row.Grp := 'W';
        Row."Line No." := 1;
        Row.Insert();
        case How.Replace(' lock', '') of
            'version':
                Version := Row.SystemRowVersion;
            'versionref':
                begin
                    Ref.GetTable(Row);
                    Version := Ref.Field(Row.FieldNo(SystemRowVersion)).Value();
                end;
            'get':
                Other.Get('W', 1);
        end;
        if How.EndsWith(' lock') then
            Params.Add('Lock', 'yes');
        Res := Host.RunPageBackgroundTask(Codeunit::"NFB Worker", Params, false);
        exit(Res.Get('Seen'));
    end;

    // The same on "NFB Trig": S, T and U are inserted, S is read, its copy fails on T with Insert(true) and runs Modify(true).
    procedure TriggerAnswer(Act: Text) Result: Text
    var
        Row: Record "NFB Trig";
        NewRow: Record "NFB Trig";
        RowCode: Text;
    begin
        foreach RowCode in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(RowCode, 1, 10);
            NewRow.Insert();
        end;
        if Act.StartsWith('committed ') then
            Commit();
        Row.Get('S');
        NewRow := Row;
        if Act.StartsWith('own ') then begin
            NewRow.Act := 'changed';
            NewRow.Modify();
        end;
        NewRow.Code := 'T';
        NewRow.Act := CopyStr(Act.Replace('committed ', '').Replace('own ', ''), 1, 30);
        if NewRow.Insert(true) then
            Error('inserted');
        asserterror begin
            NewRow.Modify(true);
            Error('written');
        end;
        Result := GetLastErrorText();
        if Result.StartsWith('Sorry, we just updated') then
            Result := 'raised short';
        if Result.StartsWith('The changes to the') then
            Result := 'raised long';
        if Result.StartsWith('The NFB Trig does not exist') then
            Result := 'no row';
        ClearLastError();
        Row.DeleteAll();
        if Act.StartsWith('committed ') then
            Commit();
    end;

    // An access of the company NFB B. setup inserts its row B/1 there and keeps its SystemId.
    local procedure InCompanyB(Access: Text)
    var
        Company: Record Company;
        Any: Record "NFB Row";
        Other: Record "NFB Other";
        Ref: RecordRef;
    begin
        Company.Name := 'NFB B';
        if Company.Insert() then;
        Any.ChangeCompany('NFB B');
        Other.ChangeCompany('NFB B');
        case Access of
            'setup':
                begin
                    // A test that was refused before its end leaves its rows.
                    Any.DeleteAll();
                    Other.DeleteAll();
                    Any.Grp := 'B';
                    Any."Line No." := 1;
                    Any.Insert();
                    CompanyBId := Any.SystemId;
                end;
            'get':
                if not Any.Get('B', 1) then
                    Error('not found');
            'getmiss':
                if Any.Get('B', 9) then
                    Error('found');
            'sysidhit':
                if not Any.GetBySystemId(CompanyBId) then
                    Error('not found');
            'sysidmiss':
                if Any.GetBySystemId(CreateGuid()) then
                    Error('found');
            'refsysidhit':
                begin
                    Ref.Open(Database::"NFB Row", false, 'NFB B');
                    if not Ref.GetBySystemId(CompanyBId) then
                        Error('not found');
                end;
            'refsysidmiss':
                begin
                    Ref.Open(Database::"NFB Row", false, 'NFB B');
                    if Ref.GetBySystemId(CreateGuid()) then
                        Error('found');
                end;
            'guardedsame':
                begin
                    Any.Grp := 'B';
                    Any."Line No." := 2;
                    if not Any.Insert() then
                        Error('not inserted');
                end;
            'statementsame':
                begin
                    Any.Grp := 'B';
                    Any."Line No." := 3;
                    Any.Insert();
                end;
            'guardedother':
                begin
                    Other.Code := 'G';
                    if not Other.Insert() then
                        Error('not inserted');
                end;
            'statementother':
                begin
                    Other.Code := 'H';
                    Other.Insert();
                end;
        end;
    end;

    local procedure RunSteps(Steps: List of [Text]; var Row: Record "NFB Row"; var NewRow: Record "NFB Row")
    var
        Inserted: Record "NFB Row";
        Var2: Record "NFB Row";
        Found: Record "NFB Row";
        Twin: Record "NFB Twin";
        Other: Record "NFB Other";
        Ref: RecordRef;
        Version: BigInteger;
        Step: Text;
    begin
        foreach Step in Steps do
            case true of
                Step = 'commit':
                    Commit();
                Step.StartsWith('b:'):
                    InCompanyB(Step.Substring(3));
                Step = 'importsix':
                    Import('T', 1, 6);
                Step = 'importone':
                    Import('A', 9, 9);
                Step = 'pagerow':
                    InsertByPage();
                Step = 'guardedrun':
                    if Codeunit.Run(Codeunit::"NFB Commit") then;
                Step = 'rollback':
                    asserterror Error('rollback');
                Step = 'locktable':
                    Var2.LockTable();
                Step = 'locksource':
                    Row.LockTable();
                Step = 'lockbuffer':
                    NewRow.LockTable();
                Step = 'lockother':
                    Other.LockTable();
                Step = 'updlock':
                    Var2.ReadIsolation := IsolationLevel::UpdLock;
                Step = 'findupdate':
                    Var2.FindSet(true);
                Step = 'lockref':
                    begin
                        Ref.Open(Database::"NFB Row");
                        Ref.LockTable();
                        Ref.Close();
                    end;
                Step = 'deleteall':
                    Var2.DeleteAll();
                Step = 'isempty':
                    if Var2.IsEmpty() then
                        Error('empty');
                Step = 'findfirst':
                    Var2.FindFirst();
                Step = 'readversion':
                    Version := Inserted.SystemRowVersion;
                Step = 'readversionref':
                    begin
                        Ref.GetTable(Inserted);
                        Version := Ref.Field(Inserted.FieldNo(SystemRowVersion)).Value();
                        Ref.Close();
                    end;
                Step = 'modifyallT':
                    begin
                        Var2.SetRange(Grp, 'T');
                        Var2.ModifyAll(Body, 'all');
                        Var2.Reset();
                    end;
                Step = 'modifyallS':
                    begin
                        Var2.SetRange(Grp, 'S');
                        Var2.SetRange("Line No.", 2);
                        Var2.ModifyAll(Body, 'all');
                        Var2.Reset();
                    end;
                Step.StartsWith('same:'):
                    begin
                        GetRow(Var2, Step);
                        Var2.Modify();
                    end;
                Step.StartsWith('mod:'):
                    begin
                        GetRow(Var2, Step);
                        Var2.Body := 'mod';
                        Var2.Modify();
                    end;
                Step.StartsWith('rename:'):
                    begin
                        GetRow(Var2, Step);
                        Var2.Rename(Var2.Grp, 9);
                    end;
                // The source row: read into Row, then taken by NewRow.
                Step = 'findset':
                    begin
                        Row.SetRange(Grp, 'S');
                        Row.FindSet();
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                Step = 'get':
                    begin
                        Row.Get('S', 1);
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                Step = 'readfirst':
                    begin
                        Row.SetRange(Grp, 'S');
                        Row.FindFirst();
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                Step = 'readnext':
                    begin
                        Row.SetFilter(Grp, 'R|S');
                        Row.FindSet();
                        Row.Next();
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                Step = 'partial':
                    begin
                        Row.SetLoadFields(Body);
                        Row.Get('S', 1);
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                Step = 'settable':
                    begin
                        Row.SetRange(Grp, 'S');
                        Row.FindSet();
                        Ref.GetTable(Row);
                        Ref.SetTable(NewRow);
                        Ref.Close();
                        NewRow.Grp := 'T';
                    end;
                Step = 'getsysid':
                    begin
                        Found.Get('S', 1);
                        Row.GetBySystemId(Found.SystemId);
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                Step = 'movekeyback':
                    NewRow."Line No." := 1;
                Step = 'copymethod':
                    begin
                        Row.Get('S', 1);
                        NewRow.Copy(Row);
                        NewRow.Grp := 'T';
                    end;
                Step = 'nocopy':
                    begin
                        NewRow.Get('S', 1);
                        Row := NewRow;
                        NewRow.Grp := 'T';
                    end;
                Step = 'owninsert':
                    begin
                        SetRow(NewRow, 'S/1');
                        NewRow.Insert();
                        Row := NewRow;
                    end;
                Step = 'ownmodify':
                    begin
                        NewRow.Get('S', 1);
                        NewRow.Body := 'own';
                        NewRow.Modify();
                        Row := NewRow;
                        NewRow.Grp := 'T';
                    end;
                Step = 'readdescending':
                    begin
                        Row.SetRange(Grp, 'S');
                        Row.Ascending(false);
                        Row.FindSet();
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                Step = 'readmarked':
                    begin
                        Row.Get('S', 1);
                        Row.Mark(true);
                        Row.MarkedOnly(true);
                        Row.FindSet();
                        NewRow := Row;
                        NewRow.Grp := 'T';
                    end;
                // The first read that can send the waiting rows.
                Step = 'sysidhit':
                    Found.GetBySystemId(Inserted.SystemId);
                Step = 'sysidmiss':
                    if Found.GetBySystemId(CreateGuid()) then
                        Error('found');
                Step = 'refsysidhit':
                    begin
                        Ref.Open(Database::"NFB Row");
                        Ref.GetBySystemId(Inserted.SystemId);
                        Ref.Close();
                    end;
                Step = 'refsysidmiss':
                    begin
                        Ref.Open(Database::"NFB Row");
                        if Ref.GetBySystemId(CreateGuid()) then
                            Error('found');
                        Ref.Close();
                    end;
                Step = 'isemptyX':
                    begin
                        Var2.SetRange(Grp, 'X');
                        if not Var2.IsEmpty() then
                            Error('rows');
                        Var2.Reset();
                    end;
                Step = 'modifyallX':
                    begin
                        Var2.SetRange(Grp, 'X');
                        Var2.ModifyAll(Body, 'all');
                        Var2.Reset();
                    end;
                Step = 'deleteallX':
                    begin
                        Var2.SetRange(Grp, 'X');
                        Var2.DeleteAll();
                        Var2.Reset();
                    end;
                Step = 'renamekey':
                    begin
                        Clear(Var2);
                        Var2.Grp := 'T';
                        Var2."Line No." := 3;
                        Var2.Rename('T', 1);
                    end;
                Step = 'transferrow':
                    begin
                        Found.Get('T', 2);
                        NewRow.TransferFields(Found, false);
                    end;
                Step = 'transfertable':
                    begin
                        Twin.Body := 'twin';
                        NewRow.TransferFields(Twin, false);
                    end;
                Step = 'getmiss':
                    if Var2.Get('X', 99) then;
                Step = 'refread':
                    begin
                        Ref.Open(Database::"NFB Row");
                        Ref.FindFirst();
                        Ref.Close();
                    end;
                Step = 'other':
                    begin
                        if Other.Get('O') then
                            Other.Delete();
                        Other.Code := 'O';
                        Other.Insert();
                    end;
                Step = 'rekey':
                    NewRow."Line No." := 2;
                Step.StartsWith('sysid:'):
                    begin
                        SetRow(Inserted, Step);
                        Inserted.SystemId := CreateGuid();
                        Inserted.Insert(false, true);
                        Clear(Inserted);
                    end;
                Step = 'movekey':
                    NewRow.Grp := 'T';
                Step = 'fresh':
                    begin
                        Clear(NewRow);
                        SetRow(NewRow, 'T/1');
                        NewRow.Body := 'fresh';
                    end;
                Step = 'insert':
                    if NewRow.Insert(true) then
                        Error('inserted');
                Step = 'transfer':
                    NewRow.TransferFields(Row, false);
                Step.StartsWith('true:'):
                    begin
                        SetRow(Inserted, Step);
                        Inserted.Insert(true);
                    end;
                Step.StartsWith('ref:'):
                    begin
                        SetRow(Inserted, Step);
                        Ref.GetTable(Inserted);
                        Ref.Insert();
                        Ref.Close();
                    end;
                else begin
                    SetRow(Inserted, Step);
                    Inserted.Insert();
                end;
            end;
    end;

    // One import inserts the rows Grp/First to Grp/Last.
    local procedure Import(Grp: Text; First: Integer; Last: Integer)
    var
        Blob: Record "NFB Blob" temporary;
        InStr: InStream;
        OutStr: OutStream;
        LineNo: Integer;
    begin
        Blob.Data.CreateOutStream(OutStr);
        OutStr.WriteText('<Root>');
        for LineNo := First to Last do
            OutStr.WriteText('<Row><Grp>' + Grp + '</Grp><LineNo>' + Format(LineNo) + '</LineNo></Row>');
        OutStr.WriteText('</Root>');
        Blob.Data.CreateInStream(InStr);
        Xmlport.Import(Xmlport::"NFB Import", InStr);
    end;

    local procedure InsertByPage()
    var
        Card: TestPage "NFB Card";
    begin
        Card.OpenNew();
        Card.Grp.SetValue('A');
        Card."Line No.".SetValue(8);
        Card.Close();
    end;

    local procedure GetRow(var Row: Record "NFB Row"; Step: Text)
    var
        Wanted: Record "NFB Row";
    begin
        SetRow(Wanted, Step);
        Row.Get(Wanted.Grp, Wanted."Line No.");
    end;

    procedure SetRow(var Row: Record "NFB Row"; Step: Text)
    var
        Parts: List of [Text];
    begin
        if Step.Contains(':') then
            Step := Step.Split(':').Get(2);
        Parts := Step.Split('/');
        Row.Grp := CopyStr(Parts.Get(1), 1, 10);
        Evaluate(Row."Line No.", Parts.Get(2));
        Row.Body := CopyStr(Step, 1, 30);
    end;
}
