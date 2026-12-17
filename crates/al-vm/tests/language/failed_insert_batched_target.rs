//! A Modify after a failed Insert whose target row was sent in one insert batch with a later row (al-runner issue 10598). The cells
//! are measured by corpus PRs 2275 (merged), 2285, 2293 (open; record/crud/FailedInsertTargetNotLast*.al), 2314, 2316, 2325 and 2327 (open;
//! FailedInsertWaitingRowsSent.al, FailedInsertReadsSend.al, FailedInsertEdgeShapes.al, FailedInsertOtherBuffers.al) and run through the assumption
//! `failed-insert-target-batched`. This file has what no cell has: every shape that refuses (al-vm `records/followed_target.rs`
//! `followed_without_cell`), the neighbors that keep the rule of `failed-insert-after-table-write`, and the boundaries of a test, a rollback and
//! a company; and one case per condition that the rule does not have.
//!
//! A case is a sequence of steps, as in the corpus file: `S/1` inserts a row, S/1 is the source row and T/1 the target row.

use al_builtins::value::Value;
use al_testkit::Built;

const SRC: &str = r#"
table 69730 "FBT Row" { fields { field(1; Grp; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Body; Text[30]) { } field(4; Parent; Code[10]) { TableRelation = "FBT Parent"; } } keys { key(PK; Grp, "Line No.") { Clustered = true; } } }
table 69739 "FBT Parent" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 69740 "FBT Blob" { fields { field(1; "Code"; Code[10]) { } field(2; Data; Blob) { } } keys { key(PK; "Code") { } } }
xmlport 69730 "FBT Import"
{
    Direction = Import; Format = Xml; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Row; "FBT Row") { fieldelement(Grp; Row.Grp) { } fieldelement(LineNo; Row."Line No.") { } } } }
}
table 69731 "FBT Other" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } field(8005; "Business Profile Id"; Text[250]) { } } keys { key(PK; Name) { } } }
xmlport 69731 "FBT Import Temp"
{
    Direction = Import; Format = Xml; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Row; "FBT Row") { UseTemporary = true; fieldelement(Grp; Row.Grp) { } fieldelement(LineNo; Row."Line No.") { } } } }
}
codeunit 69732 "FBT Commit" { trigger OnRun() begin end; }
table 69734 "FBT Heard" { fields { field(1; "Code"; Code[10]) { } field(2; Body; Text[30]) { } } keys { key(PK; "Code") { Clustered = true; } } }
codeunit 69735 "FBT Hears" { [EventSubscriber(ObjectType::Table, Database::"FBT Heard", 'OnAfterModifyEvent', '', false, false)] local procedure Hear() begin end; }
table 69736 "FBT Trig"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Act; Text[30]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
    trigger OnInsert() begin Run('insert'); end;
    trigger OnModify() begin Run('modify'); end;
    local procedure Run(Trig: Text)
    var Other: Record "FBT Other"; Any: Record "FBT Trig";
    begin
        case true of
            Act = Trig + ' other': begin Other.Code := 'W'; Other.Insert(); end;
            Act = Trig + ' row': begin Any.Get('U'); Any.Act := 'changed'; Any.Modify(); end;
            Act = Trig + ' target': begin Any.Get('T'); Any.Act := 'changed'; Any.Modify(); end;
            Act = Trig + ' commit': Commit();
            Act = Trig + ' all': begin Any.SetRange(Code, 'T'); Any.ModifyAll(Act, 'all'); end;
            Act = Trig + ' delete': begin Any.Get('T'); Any.Delete(); end;
            Act = Trig + ' replace': begin Replace(Any, true); Any.Get('U'); end;
            Act = Trig + ' replace alone': begin Replace(Any, false); Any.Get('U'); end;
        end;
    end;
    /// Deletes T and inserts a new T, and with `Later` a row after it in its batch.
    local procedure Replace(var Any: Record "FBT Trig"; Later: Boolean)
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
table 69737 "FBT Head"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; Rows; Integer) { FieldClass = FlowField; CalcFormula = count("FBT Row" where(Grp = field(Grp))); }
        field(3; "Other Code"; Code[10]) { TableRelation = "FBT Plain"; }
    }
    keys { key(PK; Grp) { Clustered = true; } }
}
table 69738 "FBT Plain" { fields { field(1; "Code"; Code[10]) { } field(2; Body; Text[30]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 69743 "FBT Six" { fields { field(1; "Code"; Code[10]) { } field(2; Way; Text[30]) { } } keys { key(PK; "Code") { Clustered = true; } } }
tableextension 69744 "FBT Six Ext" extends "FBT Six" { trigger OnAfterInsert() var C: Codeunit C; begin if Rec.Way = 'ext' then C.InsertSixth(); end; }
codeunit 69745 "FBT Six Hears"
{
    [EventSubscriber(ObjectType::Table, Database::"FBT Six", 'OnAfterInsertEvent', '', false, false)]
    local procedure Hear(var Rec: Record "FBT Six") var C: Codeunit C; begin if Rec.Way = 'sub' then C.InsertSixth(); end;
}
page 69741 "FBT Host" { PageType = Card; SourceTable = "FBT Other"; layout { area(Content) { field(CodeCtl; Rec.Code) { } } } }
codeunit 69742 "FBT Worker"
{
    trigger OnRun()
    var R: Record "FBT Plain"; Res: Dictionary of [Text, Text];
    begin
        if Page.GetBackgroundParameters().ContainsKey('Lock') then R.ReadIsolation := IsolationLevel::UpdLock;
        Res.Add('Seen', Format(R.Get('A')));
        Page.SetBackgroundTaskResult(Res);
    end;
}
codeunit 69733 C
{
    var BId: Guid;

    procedure InsertSixth()
    var R: Record "FBT Six";
    begin
        R.Code := 'R6';
        R.Insert();
    end;

    /// Rows R1 to R5 after a Commit; R6 after them (`seq`), or from the after-insert table extension trigger (`ext`) or subscriber (`sub`)
    /// of R5. Then the buffer of S fails on the row R<Target> and is modified.
    procedure SixthRow(Arg: Text) Result: Text
    var Src: Record "FBT Six"; R: Record "FBT Six"; NewRow: Record "FBT Six"; No: Integer; Way: Text; Target: Text;
    begin
        Way := Arg.Split(' ').Get(1);
        Target := Arg.Split(' ').Get(2);
        Src.Code := 'S';
        Src.Insert();
        Commit();
        for No := 1 to 5 do begin
            R.Init();
            R.Code := 'R' + Format(No);
            if No = 5 then R.Way := CopyStr(Way, 1, 30);
            R.Insert(true);
        end;
        if Way = 'seq' then InsertSixth();
        Src.Get('S');
        NewRow := Src;
        NewRow.Code := 'R' + Target;
        if NewRow.Insert() then Error('inserted');
        asserterror begin
            NewRow.Modify();
            Error('written');
        end;
        Result := GetLastErrorText() + '|' + GetLastErrorCode();
    end;

    /// What a page background task's worker sees of the waiting row A after `How` (`none`, `version`, `versionref`), with ` lock` by a
    /// locking read.
    procedure WorkerSees(How: Text): Text
    var R: Record "FBT Plain"; H: TestPage "FBT Host"; P: Dictionary of [Text, Text]; Res: Dictionary of [Text, Text]; Ref: RecordRef; V: BigInteger;
    begin
        H.OpenView();
        R.Code := 'A';
        R.Insert();
        case How.Replace(' lock', '') of
            'version': V := R.SystemRowVersion;
            'versionref': begin Ref.GetTable(R); V := Ref.Field(R.FieldNo(SystemRowVersion)).Value(); end;
        end;
        if How.EndsWith(' lock') then P.Add('Lock', 'yes');
        Res := H.RunPageBackgroundTask(Codeunit::"FBT Worker", P, false);
        exit(Res.Get('Seen'));
    end;

    procedure Answer(Sequence: Text) Result: Text
    var Row: Record "FBT Row"; NewRow: Record "FBT Row"; Stored: Record "FBT Row"; Step: Text; Used: Boolean;
    begin
        foreach Step in Sequence.Split(' ') do
            if Step = 'used' then
                Used := true
            else
                RunStep(Step, Row, NewRow);
        asserterror begin
            if Used then begin
                if not NewRow.Modify(true) then
                    Error('not modified');
            end else
                NewRow.Modify(true);
            Stored.Get('T', NewRow."Line No.");
            if Stored.Body <> NewRow.Body then
                Error('not stored');
            Error('written');
        end;
        Result := GetLastErrorText();
        if Result.StartsWith('The changes to the') then
            Result := 'long';
        Result += '|' + GetLastErrorCode();
    end;

    procedure InsertAndCommit()
    var Row: Record "FBT Row"; NewRow: Record "FBT Row"; Step: Text;
    begin
        foreach Step in 'S/1 T/1 T/2 commit'.Split(' ') do
            RunStep(Step, Row, NewRow);
    end;

    procedure AfterARollback(): Text
    begin
        Answer('S/1 T/1 T/2 findset insert transfer');
        exit(Answer('S/1 T/1 findset insert transfer'));
    end;

    /// The failed Insert(true) and the Modify(true) of a table whose trigger does `Act`.
    procedure WithATrigger(Act: Text): Text
    var Row: Record "FBT Trig"; NewRow: Record "FBT Trig"; Any: Record "FBT Trig"; Key: Text;
    begin
        foreach Key in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(Key, 1, 10);
            NewRow.Insert();
        end;
        if Act.StartsWith('committed ') then Commit();
        Row.Get('S');
        NewRow := Row;
        Any.SetRange(Code, 'T');
        if Act.StartsWith('all ') then Any.ModifyAll(Act, 'all');
        if Act.StartsWith('alltrue ') then Any.ModifyAll(Act, 'all', true);
        if Act.StartsWith('own ') then begin
            NewRow.Act := 'changed';
            NewRow.Modify();
        end;
        NewRow.Code := 'T';
        NewRow.Act := CopyStr(Act.Replace('committed ', '').Replace('own ', '').Replace('alltrue ', '').Replace('all ', ''), 1, 30);
        if NewRow.Insert(true) then Error('inserted');
        NewRow.Modify(true);
        exit('written');
    end;

    /// The waiting rows are sent by the TableRelation check of `Value`.
    procedure SentByARelation(Value: Text)
    var Row: Record "FBT Plain"; NewRow: Record "FBT Plain"; Head: Record "FBT Head"; Key: Text;
    begin
        foreach Key in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(Key, 1, 10);
            NewRow.Insert();
        end;
        if TryRelation(Head, Value) then;
        Row.Get('S');
        NewRow := Row;
        NewRow.Code := 'T';
        if NewRow.Insert() then Error('inserted');
        NewRow.Modify();
    end;

    /// A TableRelation check of `Value` while a duplicate-key Insert into its table is deferred, then a read that raises it.
    procedure RelationWhileDeferred(Value: Text) Result: Text
    var Row: Record "FBT Plain"; Again: Record "FBT Plain"; Head: Record "FBT Head";
    begin
        Row.Code := 'S';
        Row.Insert();
        Again.Code := 'S';
        Again.Insert();
        if TryRelation(Head, Value) then
            Result := 'valid'
        else
            Result := GetLastErrorText();
        ClearLastError();
        asserterror Row.FindFirst();
        Result += '|' + GetLastErrorCode();
    end;

    /// A GetBySystemId while a duplicate-key Insert into its table is deferred.
    procedure SystemIdWhileDeferred(How: Text) Result: Text
    var Row: Record "FBT Plain"; Again: Record "FBT Plain"; Ref: RecordRef; Found: Boolean;
    begin
        Row.Code := 'S';
        Row.Insert();
        Again.Code := 'S';
        Again.Insert();
        Ref.Open(Database::"FBT Plain");
        case How of
            'hit': Found := Again.GetBySystemId(Row.SystemId);
            'miss': Found := Again.GetBySystemId(CreateGuid());
            'refhit': Found := Ref.GetBySystemId(Row.SystemId);
            'refmiss': Found := Ref.GetBySystemId(CreateGuid());
        end;
        Result := Format(Found);
    end;

    [TryFunction]
    local procedure TryRelation(var Head: Record "FBT Head"; Value: Text)
    begin
        Head.Validate("Other Code", CopyStr(Value, 1, 10));
    end;

    /// With `all` a ModifyAll over the target runs before the failed Insert.
    procedure WithASubscriber(Way: Text): Text
    var Row: Record "FBT Heard"; NewRow: Record "FBT Heard"; Any: Record "FBT Heard"; Key: Text;
    begin
        foreach Key in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(Key, 1, 10);
            NewRow.Insert();
        end;
        Row.Get('S');
        NewRow := Row;
        Any.SetRange(Code, 'T');
        if Way = 'all' then Any.ModifyAll(Body, 'all');
        NewRow.Code := 'T';
        if NewRow.Insert() then Error('inserted');
        NewRow.Modify();
        exit('written');
    end;

    /// The rows and the buffer are in another company; `Lock`: in which one the table is locked.
    procedure InOtherCompany(Lock: Text): Text
    var Company: Record Company; NewRow: Record "FBT Plain"; Any: Record "FBT Plain"; Key: Text;
    begin
        Company.Name := 'FBT B';
        if Company.Insert() then;
        NewRow.ChangeCompany('FBT B');
        if Lock = 'other' then Any.ChangeCompany('FBT B');
        foreach Key in 'S T U'.Split(' ') do begin
            NewRow.Code := CopyStr(Key, 1, 10);
            NewRow.Insert();
        end;
        NewRow.Get('S');
        if Lock <> '' then Any.LockTable();
        NewRow.Code := 'T';
        if NewRow.Insert() then Error('inserted');
        NewRow.Modify();
        exit('written');
    end;

    local procedure ImportedRows(Grp: Text; First: Integer; Last: Integer) Rows: Text
    var No: Integer;
    begin
        for No := First to Last do Rows += '<Row><Grp>' + Grp + '</Grp><LineNo>' + Format(No) + '</LineNo></Row>';
    end;

    local procedure Import(Port: Integer; Rows: Text)
    var B: Record "FBT Blob" temporary; OutS: OutStream; InS: InStream;
    begin
        B.Data.CreateOutStream(OutS);
        OutS.WriteText('<Root>' + Rows + '</Root>');
        B.Data.CreateInStream(InS);
        Xmlport.Import(Port, InS);
    end;

    /// The buffer reads or writes S/1 itself; its key is T/1 then.
    local procedure OwnStep(Step: Text; var Row: Record "FBT Row"; var NewRow: Record "FBT Row")
    var Any: Record "FBT Row"; Ref: RecordRef;
    begin
        case Step of
            'own:modify': begin NewRow.Get('S', 1); NewRow.Body := 'own'; NewRow.Modify(); end;
            'own:rename': begin NewRow.Get('S', 1); NewRow.Rename('S', 15); end;
            'own:delete': begin NewRow.Get('S', 1); NewRow.Delete(); end;
            'own:refmodify':
                begin
                    NewRow.Get('S', 1);
                    Ref.GetTable(NewRow);
                    Ref.Field(3).Value := 'own';
                    Ref.Modify();
                    Ref.SetTable(NewRow);
                end;
            'own:refread':
                begin
                    Ref.Open(Database::"FBT Row");
                    Ref.Field(1).SetRange('S');
                    Ref.FindFirst();
                    Ref.SetTable(NewRow);
                    NewRow.Reset();
                end;
            'own:otherrow':
                begin
                    NewRow.Get('S', 1);
                    Any.Get('A', 1);
                    Ref.GetTable(Any);
                    Ref.SetTable(NewRow);
                end;
        end;
        Row := NewRow;
        NewRow.Grp := 'T';
        NewRow."Line No." := 1;
    end;

    local procedure RunStep(Step: Text; var Row: Record "FBT Row"; var NewRow: Record "FBT Row")
    var Any: Record "FBT Row"; Found: Record "FBT Row"; Company: Record Company; Other: Record "FBT Other"; Head: Record "FBT Head"; Parent: Record "FBT Parent"; TempRow: Record "FBT Row" temporary; Ref: RecordRef; V: BigInteger;
    begin
        case true of
            Step = 'commit': Commit();
            Step = 'import': Import(Xmlport::"FBT Import", '<Row><Grp>A</Grp><LineNo>9</LineNo></Row>');
            Step = 'importtemp': Import(Xmlport::"FBT Import Temp", '<Row><Grp>A</Grp><LineNo>9</LineNo></Row>');
            Step = 'importtarget': Import(Xmlport::"FBT Import", '<Row><Grp>T</Grp><LineNo>1</LineNo></Row><Row><Grp>T</Grp><LineNo>2</LineNo></Row>');
            Step = 'importsix': Import(Xmlport::"FBT Import", ImportedRows('T', 1, 6));
            Step = 'importone': Import(Xmlport::"FBT Import", ImportedRows('T', 1, 1));
            Step = 'importfifth': Import(Xmlport::"FBT Import", ImportedRows('A', 1, 4) + ImportedRows('T', 1, 2));
            Step = 'repeatread': Row.ReadIsolation := IsolationLevel::RepeatableRead;
            Step = 'templock': TempRow.ReadIsolation := IsolationLevel::UpdLock;
            Step.StartsWith('own:'): OwnStep(Step, Row, NewRow);
            Step = 'parentrows':
                begin
                    Parent.Code := 'P1';
                    Parent.Insert();
                    SetRow(Any, 'T/1');
                    Any.Parent := 'P1';
                    Any.Insert();
                    SetRow(Any, 'T/2');
                    Any.Insert();
                end;
            Step = 'renameparent': begin Parent.Get('P1'); Parent.Rename('P2'); end;
            Step = 'sourceagain': begin Any.Get('S', 1); Any.Delete(); InsertRow(Any, 'S/1', false); InsertRow(Any, 'S/2', false); end;
            Step = 'run': if Codeunit.Run(Codeunit::"FBT Commit") then;
            Step = 'rollback': asserterror Error('');
            Step = 'lock': Any.LockTable();
            Step = 'locksource': Row.LockTable();
            Step = 'lockbuffer': NewRow.LockTable();
            Step = 'lockother': Other.LockTable();
            Step = 'lockcompany':
                begin
                    Company.Name := 'FBT B';
                    if Company.Insert() then;
                    Any.ChangeCompany('FBT B');
                    Any.LockTable();
                end;
            Step = 'updlock': Any.ReadIsolation := IsolationLevel::UpdLock;
            Step = 'findupdate': Any.FindSet(true);
            Step = 'lockref': begin Ref.Open(Database::"FBT Row"); Ref.LockTable(); end;
            Step = 'othercompany':
                begin
                    Company.Name := 'FBT B';
                    if Company.Insert() then;
                    Any.ChangeCompany('FBT B');
                    InsertRow(Any, 'T/9', false);
                end;
            Step = 'other': begin Other.Code := 'O'; Other.Insert(); end;
            Step = 'modother': begin Other.Get('O'); Other.Modify(); end;
            Step = 'findfirst': Any.FindFirst();
            Step = 'deleteall': Any.DeleteAll();
            Step = 'modifyall': begin Any.SetRange(Grp, 'T'); Any.ModifyAll(Body, 'all'); end;
            Step = 'modifyallS': begin Any.SetRange(Grp, 'S'); Any.ModifyAll(Body, 'all'); end;
            Step = 'version': begin InsertRow(Any, 'T/1', false); V := Any.SystemRowVersion; end;
            Step = 'versionref': begin InsertRow(Any, 'T/1', false); Ref.GetTable(Any); V := Ref.Field(Any.FieldNo(SystemRowVersion)).Value(); end;
            Step = 'same': begin Any.Get('T', 1); Any.Modify(); end;
            Step = 'modifyallS2': begin Any.SetRange(Grp, 'S'); Any.SetRange("Line No.", 2); Any.ModifyAll(Body, 'all'); end;
            Step = 'modifyallX': begin Any.SetRange(Grp, 'X'); Any.ModifyAll(Body, 'all'); end;
            Step = 'modifyallXrows': begin Any.SetRange(Grp, 'X'); Any.SetRange("Line No.", 3); Any.ModifyAll(Body, 'all'); end;
            Step = 'deleteallX': begin Any.SetRange(Grp, 'X'); Any.DeleteAll(); end;
            Step = 'sameS': begin Any.Get('S', 1); Any.Modify(); end;
            Step = 'renamekey': begin Any.Grp := 'T'; Any."Line No." := 3; Any.Rename('T', 1); end;
            Step.StartsWith('guarded:'): begin SetRow(Any, Step); if not Any.Insert() then Error('not inserted'); end;
            Step = 'sysidhit': begin InsertRow(Any, 'T/2', false); Found.GetBySystemId(Any.SystemId); end;
            Step = 'sysidmiss': if Found.GetBySystemId(CreateGuid()) then Error('found');
            Step = 'refsysidhit': begin InsertRow(Any, 'T/2', false); Ref.Open(Database::"FBT Row"); Ref.GetBySystemId(Any.SystemId); end;
            Step = 'refsysidmiss': begin Ref.Open(Database::"FBT Row"); if Ref.GetBySystemId(CreateGuid()) then Error('found'); end;
            Step = 'isemptyX': begin Any.SetRange(Grp, 'X'); if not Any.IsEmpty() then Error('rows'); end;
            Step = 'countX': begin Any.SetRange(Grp, 'X'); if Any.Count() <> 0 then Error('rows'); end;
            Step = 'count': if Any.Count() = 0 then Error('no rows');
            Step = 'approx': if Any.CountApprox() = 0 then Error('no rows');
            Step = 'flowfield': begin Head.Grp := 'T'; Head.CalcFields(Rows); end;
            Step = 'descsend': begin Any.Ascending(false); Any.FindSet(); end;
            Step = 'sortsend': begin Any.SetAscending("Line No.", false); Any.FindSet(); end;
            Step = 'markedsend': begin SetRow(Any, 'S/1'); Any.Mark(true); Any.MarkedOnly(true); Any.FindSet(); end;
            Step = 'findsetX': begin Any.SetRange(Grp, 'X'); if Any.FindSet() then Error('rows'); end;
            Step = 'findfirstX': begin Any.SetRange(Grp, 'X'); if Any.FindFirst() then Error('rows'); end;
            Step = 'findlastX': begin Any.SetRange(Grp, 'X'); if Any.FindLast() then Error('rows'); end;
            Step = 'findX': begin Any.SetRange(Grp, 'X'); if Any.Find('-') then Error('rows'); end;
            Step = 'nextX': begin Any.SetRange(Grp, 'X'); if Any.Next() <> 0 then Error('rows'); end;
            Step = 'approxX': begin Any.SetRange(Grp, 'X'); if Any.CountApprox() <> 0 then Error('rows'); end;
            Step = 'flowfieldX': begin Head.Grp := 'X'; Head.CalcFields(Rows); end;
            Step = 'refgetid': begin SetRow(Any, 'S/1'); Ref.Open(Database::"FBT Row"); Ref.Get(Any.RecordId()); end;
            Step = 'refisemptyX': begin Ref.Open(Database::"FBT Row"); Ref.Field(1).SetRange('X'); if not Ref.IsEmpty() then Error('rows'); end;
            Step = 'refdeleteallX': begin Ref.Open(Database::"FBT Row"); Ref.Field(1).SetRange('X'); Ref.DeleteAll(); end;
            Step.StartsWith('up:'):
                begin
                    SetRow(Any, Step);
                    if not Found.Get(Any.Grp, Any."Line No.") then begin
                        SetRow(Found, Step);
                        Found.Insert();
                    end;
                end;
            Step = 'findsetsort': begin Row.SetRange(Grp, 'S'); Row.SetAscending("Line No.", false); Row.FindSet(); Take(Row, NewRow); end;
            Step = 'settable': begin Ref.GetTable(Row); Ref.Field(1).Value := 'T'; Ref.SetTable(NewRow); end;
            Step = 'findsetdesc': begin Row.SetRange(Grp, 'S'); Row.Ascending(false); Row.FindSet(); Take(Row, NewRow); end;
            Step = 'findsetmarked':
                begin
                    Row.Get('S', 1);
                    Row.Mark(true);
                    Row.MarkedOnly(true);
                    Row.FindSet();
                    Take(Row, NewRow);
                end;
            Step = 'transferrow': begin Any.Get('T', 2); NewRow.TransferFields(Any, false); end;
            Step = 'transfertable': NewRow.TransferFields(Other, false);
            Step = 'rename': begin Any.Get('T', 3); Any.Rename('T', 1); end;
            Step.StartsWith('mod:'): begin GetRow(Any, Step); Any.Body := 'mod'; Any.Modify(); end;
            Step.StartsWith('true:'): InsertRow(Any, Step, true);
            Step.StartsWith('ref:'): begin SetRow(Any, Step); Ref.GetTable(Any); Ref.Insert(); end;
            Step = 'findset': begin Row.SetRange(Grp, 'S'); Row.FindSet(); Take(Row, NewRow); end;
            Step = 'get': begin Row.Get('S', 1); Take(Row, NewRow); end;
            Step = 'getfirst': begin Row.SetRange(Grp, 'S'); Row.FindFirst(); Take(Row, NewRow); end;
            Step = 'getsysid': begin Any.Get('S', 1); Row.GetBySystemId(Any.SystemId); Take(Row, NewRow); end;
            Step = 'partial': begin Row.SetLoadFields(Body); Row.Get('S', 1); Take(Row, NewRow); end;
            Step = 'copy': begin Row.Get('S', 1); NewRow.Copy(Row); NewRow.Grp := 'T'; end;
            Step = 'getown': begin NewRow.Get('S', 1); NewRow.Grp := 'T'; end;
            Step = 'rekey': NewRow."Line No." := 2;
            Step = 'getmiss': if not Any.Get('X', 99) then;
            Step = 'refget': begin Ref.Open(Database::"FBT Row"); Ref.FindFirst(); end;
            Step.StartsWith('sysid:'): begin SetRow(Any, Step); Any.SystemId := CreateGuid(); Any.Insert(false, true); end;
            Step.StartsWith('ver:'): begin InsertRow(Any, Step, false); V := Any.SystemRowVersion; end;
            Step.StartsWith('verref:'): begin InsertRow(Any, Step, false); Ref.GetTable(Any); V := Ref.Field(Any.FieldNo(SystemRowVersion)).Value(); end;
            Step = 'own': begin InsertRow(NewRow, 'S/1', false); Row := NewRow; NewRow.Grp := 'T'; end;
            Step = 'fresh': begin SetRow(NewRow, 'T/1'); NewRow.Body := 'fresh'; end;
            Step = 'insert': if NewRow.Insert(true) then Error('inserted');
            Step = 'transfer': NewRow.TransferFields(Row, false);
            Step = 'othercompanyread': begin OtherCompany(Any); if Any.FindSet() then; end;
            Step.StartsWith('b:'): InCompanyB(Step.Substring(3));
            Step = 'othercompanytable':
                begin
                    OtherCompany(Any);
                    Other.ChangeCompany('FBT B');
                    Other.Code := 'C';
                    Other.Insert();
                end;
            Step = 'lockrefother': begin Ref.Open(Database::"FBT Other"); Ref.LockTable(); end;
            Step = 'lockrefcompany': begin OtherCompany(Any); Ref.Open(Database::"FBT Row", false, 'FBT B'); Ref.LockTable(); end;
            Step = 'refupdlock': begin Ref.Open(Database::"FBT Row"); Ref.ReadIsolation := IsolationLevel::UpdLock; Ref.FindFirst(); end;
            Step = 'twice': begin Take(Row, NewRow); Take(Row, NewRow); end;
            Step = 'chain': begin Found := Row; Take(Found, NewRow); end;
            Step = 'copied': begin NewRow.Copy(Row); NewRow.Reset(); NewRow.Grp := 'T'; end;
            Step = 'read': begin Row.SetRange(Grp, 'S'); Row.FindSet(); end;
            Step = 'again': begin InsertRow(Any, 'T/1', false); Any.Body := 'again'; Any.ModifyAll(Body, 'all'); end;
            Step = 'guardedfails': begin SetRow(Any, 'T/1'); if Any.Insert() then Error('inserted'); end;
            Step = 'rekeyback': NewRow."Line No." := 1;
            Step = 'renamelast': begin Any.Get('T', 2); Any.Rename('T', 5); end;
            Step = 'keepkey': NewRow := Row;
            else InsertRow(Any, Step, false);
        end;
    end;

    /// An access of company FBT B. `setup` inserts its row B/1 and keeps its SystemId.
    local procedure InCompanyB(Access: Text)
    var Any: Record "FBT Row"; Found: Record "FBT Row"; Other: Record "FBT Other"; Head: Record "FBT Head"; Ref: RecordRef;
    begin
        OtherCompany(Any);
        OtherCompany(Found);
        Other.ChangeCompany('FBT B');
        Head.ChangeCompany('FBT B');
        case Access of
            'setup': begin InsertRow(Any, 'B/1', false); BId := Any.SystemId; end;
            'sysidhit': if not Found.GetBySystemId(BId) then Error('not found');
            'sysidmiss': if Found.GetBySystemId(CreateGuid()) then Error('found');
            'refsysidhit': begin Ref.Open(Database::"FBT Row", false, 'FBT B'); if not Ref.GetBySystemId(BId) then Error('not found'); end;
            'refsysidmiss': begin Ref.Open(Database::"FBT Row", false, 'FBT B'); if Ref.GetBySystemId(CreateGuid()) then Error('found'); end;
            'get': if not Found.Get('B', 1) then Error('not found');
            'getmiss': if Found.Get('B', 9) then Error('found');
            'approx': if Found.CountApprox() < 0 then Error('count');
            'flowfield': begin Head.Grp := 'T'; Head.CalcFields(Rows); end;
            'guardedother': begin Other.Code := 'G'; if not Other.Insert() then Error('not inserted'); end;
            'guardedsame': begin SetRow(Any, 'B/2'); if not Any.Insert() then Error('not inserted'); end;
            'statementother': begin Other.Code := 'H'; Other.Insert(); end;
        end;
    end;

    local procedure OtherCompany(var R: Record "FBT Row")
    var Company: Record Company;
    begin
        Company.Name := 'FBT B';
        if Company.Insert() then;
        R.ChangeCompany('FBT B');
    end;

    /// The buffer is a parameter that got the source row by value, or the RecordRef of GetTable.
    procedure HandedOn(Way: Text) Result: Text
    var Row: Record "FBT Row"; NewRow: Record "FBT Row"; Ref: RecordRef; Step: Text; Rows: Text;
    begin
        Rows := 'S/1 T/1 T/2';
        if Way.EndsWith(' last') then Rows := 'S/1 T/1';
        foreach Step in (Rows + ' read').Split(' ') do
            RunStep(Step, Row, NewRow);
        asserterror begin
            if Way.StartsWith('value') then
                ModifyByValue(Row)
            else begin
                if Way.StartsWith('refread') then begin
                    Ref.Open(Database::"FBT Row");
                    Ref.Field(1).SetRange('S');
                    Ref.FindFirst();
                end else
                    Ref.GetTable(Row);
                Ref.Field(1).Value := 'T';
                if Ref.Insert(true) then Error('inserted');
                Ref.Modify(true);
            end;
            Error('written');
        end;
        Result := GetLastErrorText() + '|' + GetLastErrorCode();
    end;

    local procedure ModifyByValue(NewRow: Record "FBT Row")
    begin
        NewRow.Grp := 'T';
        if NewRow.Insert(true) then Error('inserted');
        NewRow.Modify(true);
    end;

    local procedure Take(var Row: Record "FBT Row"; var NewRow: Record "FBT Row")
    begin
        NewRow := Row;
        NewRow.Grp := 'T';
    end;

    local procedure InsertRow(var R: Record "FBT Row"; Step: Text; RunTrigger: Boolean)
    begin
        SetRow(R, Step);
        if RunTrigger then R.Insert(true) else R.Insert();
    end;

    local procedure GetRow(var R: Record "FBT Row"; Step: Text)
    var W: Record "FBT Row";
    begin
        SetRow(W, Step);
        R.Get(W.Grp, W."Line No.");
    end;

    local procedure SetRow(var R: Record "FBT Row"; Step: Text)
    begin
        if Step.Contains(':') then
            Step := Step.Split(':').Get(2);
        R.Grp := CopyStr(Step.Split('/').Get(1), 1, 10);
        Evaluate(R."Line No.", Step.Split('/').Get(2));
        R.Body := CopyStr(Step, 1, 30);
    end;
}
"#;

const SHORT: &str = "Sorry, we just updated this page. Reopen it, and try again.|DB:RecordChanged";

/// The answer of the cell `steps`, or the refusal.
fn answer(steps: &str) -> String {
    answer_of("Answer", steps)
}

/// What the procedure `name` gives for `arg`: its text, or its error or refusal.
fn answer_of(name: &str, arg: &str) -> String {
    let mut b = Built::from_source(SRC);
    let (oi, ri) = b.routine_in("C", name);
    match b.call(oi, ri, vec![Value::Text(arg.into())]) {
        Ok((Value::Text(t), _)) => t.as_str().to_string(),
        Ok((v, _)) => format!("{v:?}"),
        Err(s) => format!("{s:?}"),
    }
}

/// Checks every case and names all that differ.
fn check(cases: &[(&str, &str)]) {
    let wrong: Vec<String> = (cases.iter())
        .map(|(steps, want)| (steps, want, answer(steps)))
        .filter(|(_, want, got)| !got.contains(*want))
        .map(|(steps, want, got)| format!("{steps}\n  want {want}\n  got  {got}"))
        .collect();
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// A row sent in one batch with a later row raises: A3, I1 and M7 of the corpus file, whose version readings the runner refuses.
#[test]
fn a_followed_target_raises() {
    check(&[
        ("S/1 T/1 T/2 findset insert transfer", SHORT),
        ("S/1 T/1 T/2 commit findset insert transfer", SHORT),
        ("other S/1 T/1 modother T/2 findset insert transfer", SHORT),
    ]);
}

/// A target that is no followed row, a buffer that is never read, and the buffer of an Insert of the same batch keep the answer of
/// `version_after_table_write`.
#[test]
fn other_targets_keep_their_answer() {
    check(&[
        ("S/1 T/1 findset insert transfer", "written|"),
        ("S/1 T/1 T/2 mod:T/1 findset insert transfer", "written|"),
        ("S/1 T/1 findfirst T/2 findset insert transfer", "written|"),
        ("S/1 T/1 commit get insert transfer", "long|DB:RecordChanged"),
        ("S/1 T/1 T/2 fresh insert", "written|"),
        ("own T/1 T/2 insert transfer", "written|"),
        ("own T/1 T/2 refget insert transfer", "written|"),
        ("S/1 T/1 lock findset insert transfer", "written|"),
    ]);
}

/// What the rule does not ask, one case each: how the rows were inserted, how many they are and what sent them, what was written or
/// committed before the failed Insert, how the source row was read and how the buffer was filled.
#[test]
fn what_the_rule_does_not_ask() {
    check(&[
        // R4, X1, P1; a Modify before the batch; V1's send.
        ("true:S/1 true:T/1 true:T/2 findset insert transfer", SHORT),
        ("S/1 S/2 S/3 S/4 S/5 S/6 T/1 T/2 findset insert transfer", SHORT),
        ("X/1 deleteall S/1 T/1 T/2 findset insert transfer", SHORT),
        ("S/1 mod:S/1 T/1 T/2 findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findfirst findset insert transfer", SHORT),
        // D11, P2, L5, P3.
        ("S/1 S/2 T/1 T/2 mod:S/2 mod:T/2 findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset modifyallS insert transfer", SHORT),
        ("S/1 T/1 T/2 findset other insert transfer", SHORT),
        ("S/1 T/1 T/2 commit commit commit get insert transfer", SHORT),
        ("S/1 T/1 T/2 commit run get insert transfer", SHORT),
        // V1, V3, P4, U4, U2.
        ("S/1 T/1 T/2 getfirst insert transfer", SHORT),
        ("S/1 T/1 T/2 partial insert transfer", SHORT),
        ("S/1 T/1 T/2 getown insert", SHORT),
        ("S/1 T/1 T/2 findset insert", SHORT),
        ("S/1 T/1 T/2 findset insert transfer used", SHORT),
    ]);
}

/// What BC sends with a batch, whoever inserted the rows (I1 to I4 of corpus PR 2325), and what sends it: an access of the table in another
/// company sends the waiting rows of this one (O1, O2), and so does an Insert of any table there and a read of a waiting row's
/// SystemRowVersion (corpus PR 1831, RowVersionBulkFlush.al:24-37 and :49-52).
#[test]
fn what_is_a_batch() {
    check(&[
        ("ref:S/1 ref:T/1 ref:T/2 findset insert transfer", SHORT),
        ("S/1 T/1 ref:T/2 findset insert transfer", SHORT),
        ("sysid:S/1 sysid:T/1 sysid:T/2 findset insert transfer", SHORT),
        ("S/1 T/1 sysid:T/2 findset insert transfer", SHORT),
        ("own sysid:T/1 T/2 insert transfer", "written|"),
        ("S/1 T/1 othercompany T/2 findset insert transfer", "written|"),
        ("S/1 T/1 othercompanyread T/2 findset insert transfer", "written|"),
        ("S/1 T/1 othercompanytable T/2 findset insert transfer", "written|"),
        ("S/1 T/1 T/2 othercompany findset insert transfer", SHORT),
        ("S/1 version T/2 findset insert transfer", "written|"),
        // Q2, Q4 and Q5 of corpus PR 2327: a read through FieldRef.Value sends too, and a row that an XMLport import inserts is one of the batch.
        ("S/1 versionref T/2 findset insert transfer", "written|"),
        ("S/1 T/1 import T/2 findset insert transfer", SHORT),
        ("S/1 T/1 import findset insert transfer", SHORT),
        // Q6: the import inserts the target itself, while no row waits.
        ("S/1 commit importtarget findset insert transfer", SHORT),
        ("S/1 commit import T/1 findset insert transfer", "written|"),
        // A temporary row is none of the table's.
        ("S/1 T/1 importtemp findset insert transfer", "written|"),
        // N1 to N5 of corpus PR 2331: the imported row is one of the five that end the batch.
        ("S/1 commit importsix findset insert transfer", SHORT),
        ("S/1 commit importfifth findset insert transfer", "written|"),
        ("S/1 S/2 S/3 import T/1 T/2 findset insert transfer", "written|"),
        ("S/1 S/2 import T/1 T/2 findset insert transfer", SHORT),
        // The batch after it starts with the next row, whoever inserted the fifth.
        ("S/1 S/2 S/3 S/4 import T/1 T/2 findset insert transfer", SHORT),
        ("S/1 S/2 S/3 import S/4 T/1 T/2 findset insert transfer", SHORT),
        // A read outside the record methods sends rows that only an import inserted.
        ("S/1 commit importone approx T/2 findset insert transfer", "written|"),
    ]);
}

/// M1 to M7 and RB1 to RB4: a ModifyAll, an unchanged Modify and a change that is rolled back leave the target what it was. M8: a Rename
/// does not.
#[test]
fn what_changes_the_target() {
    check(&[
        ("S/1 T/1 T/2 findset modifyall insert transfer", SHORT),
        ("S/1 T/1 T/2 modifyall findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findfirst modifyall findset insert transfer", SHORT),
        ("S/1 again T/2 findset insert transfer", "written|"),
        ("S/1 T/1 T/2 same findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset sameS same insert transfer", SHORT),
        ("S/1 T/1 T/2 same commit get insert transfer", SHORT),
        ("S/1 T/1 T/2 findset renamelast insert transfer", SHORT),
        // Q3 of corpus PR 2327: the Rename of a row that the target relates to is none either.
        ("S/1 parentrows findset renameparent insert transfer", SHORT),
        ("S/1 parentrows renameparent findset insert transfer", SHORT),
        ("S/1 T/1 T/2 modifyall mod:T/1 findset insert transfer", "written|"),
        ("S/1 T/1 T/2 findset commit rollback insert transfer", SHORT),
        ("S/1 T/1 T/2 findset commit other rollback insert transfer", SHORT),
        ("S/1 T/1 T/2 findset commit mod:T/2 rollback insert transfer", SHORT),
        ("S/1 T/1 T/2 findset commit mod:T/1 rollback insert transfer", SHORT),
        ("S/1 T/3 T/2 findset rename insert transfer", "written|"),
        // U3 of corpus PR 2293.
        ("S/1 T/1 findset insert transfer used", "written|"),
        // No cell has the Rename before the read.
        (
            "S/1 T/3 T/2 rename findset insert transfer",
            "in a shape no test measures",
        ),
        (
            "S/1 T/3 T/2 renamekey findset insert transfer",
            "in a shape no test measures",
        ),
    ]);
}

/// M10, M4, M11, M13, M14, M16 and M18 to M20: a LockTable that holds at the Modify, before or after the FindSet, by any variable and
/// also a second time, is written. M12, M15 and M17: a Commit ends the lock, also for a source row read under it.
#[test]
fn a_modify_under_a_locktable_is_written() {
    check(&[
        ("lock S/1 T/1 T/2 findset insert transfer", "written|"),
        ("S/1 T/1 lock T/2 findset insert transfer", "written|"),
        ("S/1 T/1 T/2 lock findset insert transfer", "written|"),
        ("S/1 T/1 T/2 commit lock findset insert transfer", "written|"),
        ("S/1 T/1 lock T/2 commit findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset lock insert transfer", "written|"),
        ("S/1 T/1 T/2 lock findset commit insert transfer", SHORT),
        ("S/1 T/1 T/2 findset insert lock transfer", "written|"),
        ("S/1 T/1 T/2 lock get commit insert transfer", SHORT),
        ("S/1 T/1 T/2 findset locksource insert transfer", "written|"),
        ("S/1 T/1 T/2 findset lockbuffer insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lock findset insert transfer", "written|"),
        // One Commit ends both.
        ("S/1 T/1 T/2 lock lock findset commit insert transfer", SHORT),
    ]);
}

/// W1 to W3, and what is not asked under the LockTable: the read, the writes after it, how often it was called, and other locks beside it.
#[test]
fn what_the_rule_does_not_ask_under_a_locktable() {
    check(&[
        ("S/1 T/1 T/2 lock get insert transfer", "written|"),
        ("S/1 T/1 T/2 get lock insert transfer", "written|"),
        ("S/1 T/1 T/2 lock findset mod:T/2 insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lock lock findset insert transfer", "written|"),
        ("S/1 T/1 T/2 commit findset lock insert transfer", "written|"),
        ("S/1 T/1 T/2 findset commit lock insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lockother findset insert transfer", "written|"),
        ("S/1 T/1 T/2 lock lockcompany findset insert transfer", "written|"),
    ]);
}

/// Z1 and Z2: a locking ReadIsolation and `FindSet(true)` are no LockTable. A Commit ends every other lock too.
#[test]
fn a_locking_read_and_an_ended_lock_raise() {
    check(&[
        ("S/1 T/1 T/2 updlock findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findupdate findset insert transfer", SHORT),
        ("S/1 T/1 T/2 lockref commit get insert transfer", SHORT),
        ("S/1 T/1 T/2 lockother commit get insert transfer", SHORT),
        ("S/1 T/1 T/2 lockcompany commit get insert transfer", SHORT),
    ]);
}

/// Z5, Z5b, Z6, Z6b and Z6r: a LockTable of another table or in another company changes nothing. F2 of corpus PR 2315: one through a
/// RecordRef is a LockTable. L1 of corpus PR 2327: a locking ReadIsolation of a RecordRef is none.
#[test]
fn which_lock_is_one() {
    check(&[
        ("S/1 T/1 T/2 lockref findset insert transfer", "written|"),
        ("S/1 T/1 T/2 lockother lockref findset insert transfer", "written|"),
        ("S/1 T/1 T/2 lockother findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset insert lockother transfer", SHORT),
        ("S/1 T/1 T/2 lockrefother findset insert transfer", SHORT),
        ("S/1 T/1 T/2 lockcompany findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset insert lockcompany transfer", SHORT),
        ("S/1 T/1 T/2 lockrefcompany findset insert transfer", SHORT),
        ("S/1 T/1 T/2 refupdlock findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset refupdlock insert transfer", SHORT),
        ("S/1 T/1 T/2 refupdlock lockref findset insert transfer", "written|"),
        // L3 to L5 of corpus PR 2327.
        (
            "S/1 repeatread commit T/1 T/2 findset repeatread insert transfer",
            SHORT,
        ),
        ("S/1 T/1 T/2 findset refupdlock lockrefother insert transfer", SHORT),
        ("S/1 T/1 T/2 findset templock insert transfer", SHORT),
    ]);
}

/// FB1 to FB6, GB1 to GB6 and FB1t to FB6t: the way from the variable that read the row to the buffer does not matter, for a target with a
/// later row and for one without.
#[test]
fn the_way_to_the_buffer_does_not_matter() {
    for way in ["twice", "chain", "copied", "settable"] {
        check(&[
            (&format!("S/1 T/1 T/2 read {way} insert transfer"), SHORT),
            (&format!("S/1 T/1 read {way} insert transfer"), "written|"),
        ]);
    }
    check(&[
        ("S/1 T/1 T/2 copy insert transfer", SHORT),
        ("S/1 T/1 T/2 getsysid insert transfer", SHORT),
        // S1 to S3n of corpus PR 2325 have the orders and marks of the read; another row's fields are another way.
        ("S/1 A/1 T/1 T/2 getown read settable insert transfer", SHORT),
        // A shape that the older rule does not know: after a SetTable main raises.
        (
            "S/1 T/3 T/2 rename findset settable insert transfer",
            "long|DB:RecordChanged",
        ),
    ]);
    for (way, want) in [
        ("value", SHORT),
        ("value last", "written|"),
        ("ref", SHORT),
        ("ref last", "written|"),
    ] {
        let got = answer_of("HandedOn", way);
        assert!(got.contains(want), "{way}: {got}");
    }
}

/// X1 to X6: the last failure counts, and one of another variable changes nothing. Y1 to Y4: the row of the key at the Modify decides. Z1 to
/// Z4, Z7 and Z8: a write, a Commit or an ended LockTable after the failure changes nothing.
#[test]
fn what_comes_after_the_failure() {
    check(&[
        ("S/1 T/1 T/2 findset insert insert transfer", SHORT),
        ("S/1 T/1 T/2 findset insert findset insert transfer", SHORT),
        ("S/1 T/1 T/2 findset rekey insert rekeyback insert transfer", SHORT),
        ("S/1 T/1 T/2 findset insert guardedfails transfer", SHORT),
        ("S/1 T/1 T/2 T/3 findset insert rekey", SHORT),
        ("S/1 T/1 T/2 findset rekey insert rekeyback", SHORT),
        ("S/1 T/1 T/2 findset insert other transfer", SHORT),
        ("S/1 T/1 T/2 findset insert mod:T/2 transfer", SHORT),
        ("S/1 T/1 T/2 findset insert A/1 transfer", SHORT),
        ("S/1 T/1 T/2 findset insert othercompany transfer", SHORT),
        ("S/1 T/1 T/2 get insert commit transfer", SHORT),
        ("S/1 T/1 T/2 get insert other commit transfer", SHORT),
        ("S/1 T/1 T/2 findset insert lock commit transfer", SHORT),
        // X3: the target of the second failure is the last row.
        ("S/1 T/1 T/2 findset insert rekey insert transfer", "written|"),
    ]);
}

/// W1 to W5, R1, R3, K1 and K2 of corpus PR 2327: which read or write gave the buffer its version, and whether its key moved, does not matter.
#[test]
fn what_gave_the_buffer_its_version_does_not_matter() {
    check(&[
        // W1: the own Insert in an earlier transaction. O1 of corpus PR 2331: in an earlier batch of the same one.
        ("own commit T/1 T/2 insert transfer", SHORT),
        ("own findfirst T/1 T/2 insert transfer", SHORT),
        ("lock own findfirst T/1 T/2 insert transfer", "written|"),
        ("S/1 commit own:modify T/1 T/2 insert transfer", SHORT),
        ("S/1 commit own:rename T/1 T/2 insert transfer", SHORT),
        ("S/1 commit own:delete T/1 T/2 insert transfer", SHORT),
        ("S/1 commit own:refmodify T/1 T/2 insert transfer", SHORT),
        ("S/1 T/1 T/2 own:refread insert transfer", SHORT),
        ("S/1 A/1 T/1 T/2 own:otherrow insert transfer", SHORT),
        ("S/1 S/2 T/1 read keepkey modifyallS insert transfer", SHORT),
        ("S/1 T/1 T/2 read keepkey sourceagain insert transfer", SHORT),
    ]);
    let got = answer_of("HandedOn", "refread");
    assert!(got.contains(SHORT), "{got}");
}

/// O1 of corpus PR 2327. No cell has a LockTable with it: the older rule answers, which refuses another company.
#[test]
fn rows_of_another_company_raise() {
    for (lock, want) in [
        ("", "Sorry, we just updated this page"),
        ("own", "in a shape no test measures"),
        ("other", "in a shape no test measures"),
    ] {
        let got = answer_of("InOtherCompany", lock);
        assert!(got.contains(want), "{lock}: {got}");
    }
}

/// E0 to E12 of corpus PR 2325 have a table extension and subscribers. G7 of corpus PR 2327: with a subscriber a ModifyAll writes row by
/// row, and changes the target.
#[test]
fn a_table_with_a_subscriber_raises() {
    let got = answer_of("WithASubscriber", "");
    assert!(got.contains("Sorry, we just updated this page"), "{got}");
    assert_eq!(answer_of("WithASubscriber", "all"), "written");
}

/// The rows of a transaction that was rolled back are no followed rows of the next one.
#[test]
fn a_rollback_takes_the_batch_back() {
    let r = Built::from_source(SRC).run_in("C", "AfterARollback");
    assert!(al_testkit::text(r).starts_with("written|"));
}

/// Rows that a baseline restores come from before the session: the older rule answers, through the assumption. The routes: the
/// baseline itself, and one read back from its bytes.
#[test]
fn restored_rows_of_a_batch_keep_the_older_rule() {
    for through_bytes in [false, true] {
        let mut b = Built::from_source(SRC);
        let (oi, ri) = b.routine_in("C", "InsertAndCommit");
        b.call(oi, ri, vec![]).expect("the rows are inserted");
        let mut baseline = b.session.capture_baseline();
        if through_bytes {
            let bytes = baseline.to_bytes().expect("plain values");
            baseline = al_vm::Baseline::from_bytes(&bytes).expect("what to_bytes wrote reads back");
        }
        b.session.restore_baseline(&baseline);
        let (oi, ri) = b.routine_in("C", "Answer");
        let got = match b.call(oi, ri, vec![Value::Text("get insert transfer".into())]) {
            Ok((v, _)) => format!("{v:?}"),
            Err(s) => format!("{s:?}"),
        };
        assert!(
            got.contains("long|DB:RecordChanged"),
            "through bytes {through_bytes}: {got}"
        );
    }
}

/// Every read and bulk write sends the waiting rows, with a row or without one: corpus PR 2314 N1 to N6 and H1 to H7, corpus PR 2316.
/// After the two rows the Modify raises; between them it writes, as T/1 was the last row of its batch.
#[test]
fn every_read_sends_the_waiting_rows() {
    let reads = "findfirst count getmiss findsetX findfirstX findlastX findX nextX isemptyX countX modifyallX deleteallX sysidmiss refsysidmiss approx \
                 approxX flowfield flowfieldX refget refgetid refisemptyX descsend sortsend markedsend";
    let mut cases = Vec::new();
    for read in reads.split_whitespace() {
        cases.push((format!("S/1 T/1 T/2 {read} findset insert transfer"), SHORT));
        cases.push((format!("S/1 T/1 {read} T/2 findset insert transfer"), "written|"));
    }
    // These two steps insert T/2 themselves.
    cases.push(("S/1 T/1 sysidhit findset insert transfer".into(), SHORT));
    cases.push(("S/1 T/1 refsysidhit findset insert transfer".into(), SHORT));
    // G2: the Get before each Insert sends the row before it.
    cases.push(("up:S/1 up:T/1 up:T/2 findset insert transfer".into(), "written|"));
    // Between the rows the older rule refuses a write through a RecordRef (`version_entry.rs` `write_verdict`).
    cases.push(("S/1 T/1 T/2 refdeleteallX findset insert transfer".into(), SHORT));
    let cases: Vec<_> = cases.iter().map(|(steps, want)| (steps.as_str(), *want)).collect();
    check(&cases);
}

/// BgTaskInsertQueue.al:783 has a TableRelation check that finds its row, L1 of corpus PR 2316 one that fails.
#[test]
fn a_relation_check_sends_the_waiting_rows() {
    for value in ["S", "X"] {
        let got = answer_of("SentByARelation", value);
        assert!(got.contains("Sorry, we just updated this page"), "{value}: {got}");
    }
}

/// The buffer of an Insert of the same batch keeps the older rule. In an earlier batch its Insert is a source like any other (O1 and O2 of
/// corpus PR 2331).
#[test]
fn an_own_insert_buffer_keeps_the_older_rule_in_its_batch_only() {
    check(&[
        ("own count T/1 T/2 insert transfer", SHORT),
        ("own count T/1 insert transfer", "written|"),
        ("own versionref T/2 insert transfer", "written|"),
        ("own S/2 S/3 import T/1 T/2 insert transfer", "written|"),
    ]);
}

/// A row that another statement changed leaves the other rows of its batch what they were.
#[test]
fn a_write_changes_only_its_own_row() {
    check(&[
        ("S/1 T/1 T/2 sameS findset insert transfer", SHORT),
        ("S/1 S/2 T/1 T/2 modifyallS2 findset insert transfer", SHORT),
        ("S/1 S/2 T/1 T/2 findfirst modifyallS2 findset insert transfer", SHORT),
        ("S/1 S/2 T/1 T/2 mod:S/2 findset insert transfer", SHORT),
    ]);
}

/// I2 of the corpus file, and what it does not have: a Commit or a write between the read and the failed Insert, a table with a trigger, and
/// a target that was in no batch.
#[test]
fn a_committed_find_of_a_last_row_is_served_only_as_measured() {
    const MAIN: &str = "buffer from a Find (not pinned)";
    check(&[
        ("S/1 T/1 commit findset insert transfer", "long|DB:RecordChanged"),
        ("S/1 T/1 commit findset commit insert transfer", MAIN),
        ("S/1 T/1 commit findset other insert transfer", MAIN),
        (
            "S/1 X/3 X/2 modifyallXrows guarded:T/1 commit findset insert transfer",
            MAIN,
        ),
    ]);
}

/// V1 and V2 of corpus PR 2314 and D2 of corpus PR 2316: the order and the marks of the source read do not matter.
#[test]
fn a_marked_or_descending_source_read_raises() {
    check(&[
        ("S/1 T/1 T/2 findsetdesc insert transfer", SHORT),
        ("S/1 T/1 T/2 findfirst findsetmarked insert transfer", SHORT),
        ("S/1 T/1 T/2 findfirst findsetsort insert transfer", SHORT),
    ]);
}

/// F1 to F6 of corpus PR 2314: fields that TransferFields takes from another row or table bring no version with them. Those of
/// RecordRef.SetTable bring theirs (FB5 and GB5 of corpus PR 2325).
#[test]
fn fields_of_another_record_keep_the_version() {
    check(&[
        ("S/1 T/1 T/2 findset insert transferrow", SHORT),
        ("S/1 T/1 T/2 findset transferrow insert", SHORT),
        ("S/1 T/1 T/2 findset insert transfertable", SHORT),
        ("S/1 T/1 T/2 lock findset insert transferrow", "written|"),
        ("S/1 T/1 T/2 findset settable insert", SHORT),
    ]);
}

/// T0 to T6 of corpus PR 2314: a trigger that writes another table or another row changes nothing, and BC writes when one modified the
/// target (T3, T6). G8 to G10 of corpus PR 2327: it raises when the source row was read before any write, is written when the buffer
/// wrote its own row, and a ModifyAll in the trigger is no change. G2 and G3: a ModifyAll before the failed Insert changes the target only
/// with its trigger. A trigger that deletes the target leaves no row to modify (E1 of corpus PR 2331). One that replaces it with a new row
/// changes it, also when the new row is followed itself: no cell has that, and the older rule answers as for "modify target".
#[test]
fn a_trigger_that_changes_the_target_is_a_change() {
    const SORRY: &str = "Sorry, we just updated this page";
    for (act, want) in [
        ("nothing", SORRY),
        ("insert other", SORRY),
        ("insert row", SORRY),
        ("insert target", "written"),
        ("insert commit", SORRY),
        ("modify other", SORRY),
        ("modify row", SORRY),
        ("modify target", "written"),
        ("committed modify target", "The changes to the"),
        ("own modify target", "written"),
        ("modify all", SORRY),
        ("all nothing", SORRY),
        ("alltrue nothing", "written"),
        ("modify delete", "The FBT Trig does not exist."),
        ("modify replace", "written"),
        ("modify replace alone", "written"),
        ("modify commit", SORRY),
    ] {
        let got = answer_of("WithATrigger", act);
        assert!(got.contains(want), "{act}: {got}");
    }
}

/// A deferred duplicate key at two reads outside the record methods: a TableRelation check raises its own error or
/// none, and the next read of the table raises the duplicate; a GetBySystemId refuses.
#[test]
fn a_deferred_duplicate_at_an_indirect_read() {
    assert_eq!(answer_of("RelationWhileDeferred", "S"), "valid|DB:RecordExists");
    let miss = answer_of("RelationWhileDeferred", "X");
    assert!(
        miss.contains("cannot be found in the related table (FBT Plain)") && miss.ends_with("|DB:RecordExists"),
        "{miss}"
    );
    for how in ["hit", "miss", "refhit", "refmiss"] {
        let got = answer_of("SystemIdWhileDeferred", how);
        let want = "GetBySystemId of FBT Plain while the error of an Insert into it is deferred";
        assert!(got.contains(want), "{how}: {got}");
    }
}

/// A read of a waiting row's SystemRowVersion ends its batch for this rule only: a page background task's worker, by an ordinary or a
/// locking read, sees what it sees without that read (al-runner issue 10598; no cell has a worker after it).
#[test]
fn a_version_read_leaves_what_a_worker_sees() {
    assert_eq!(answer_of("WorkerSees", "none"), "No");
    for lock in ["", " lock"] {
        let none = answer_of("WorkerSees", &format!("none{lock}"));
        for how in ["version", "versionref"] {
            assert_eq!(answer_of("WorkerSees", &format!("{how}{lock}")), none, "{how}{lock}");
        }
    }
}

/// An access of the table in another company sends the rows that wait here when it is a record method or a statement Insert (O1 and O2
/// of corpus PR 2325, RowVersionBulkFlush.al:49-52 of corpus PR 1831): T/1 is then the last row of its batch. GetBySystemId through a
/// Record or a RecordRef, CountApprox, a FlowField and an Insert of another table that is not queued may send them too, which no cell
/// has: the batch is in doubt and the older rule answers, which writes here (al-runner issue 10598). With the row of the other company
/// inserted in the open transaction or committed before, the same.
#[test]
fn an_unmeasured_access_in_another_company_leaves_the_batch_in_doubt() {
    // A GetBySystemId that finds the row of the other company is not here: the runtime looks the SystemId up in the session company
    // (recmeta.rs `first_row_where`), as on main.
    const ACCESSES: [&str; 9] = [
        "get",
        "getmiss",
        "guardedsame",
        "statementother",
        "sysidmiss",
        "refsysidmiss",
        "approx",
        "flowfield",
        "guardedother",
    ];
    let mut cases = Vec::new();
    for access in ACCESSES {
        cases.push((
            format!("b:setup commit S/1 T/1 b:{access} T/2 findset insert transfer"),
            "written|",
        ));
        cases.push((
            format!("b:setup S/1 T/1 b:{access} T/2 findset insert transfer"),
            "written|",
        ));
    }
    // Without the access the two rows are one batch.
    cases.push(("b:setup commit S/1 T/1 T/2 findset insert transfer".into(), SHORT));
    let cases: Vec<_> = cases.iter().map(|(steps, want)| (steps.as_str(), *want)).collect();
    check(&cases);
}

/// Five rows end a batch; a sixth from the after-insert table extension trigger or subscriber of the fifth may join it or start the next on
/// BC, which no cell has: the batch is in doubt and the older rule answers, which writes here (al-runner issue 10598).
#[test]
fn a_sixth_row_from_the_fifth_rows_hooks_leaves_the_batch_in_doubt() {
    for (arg, want) in [
        ("seq 4", SHORT),
        ("seq 5", "written|"),
        ("seq 6", "written|"),
        ("ext 4", "written|"),
        ("ext 5", "written|"),
        ("ext 6", "written|"),
        ("sub 4", "written|"),
        ("sub 5", "written|"),
        ("sub 6", "written|"),
    ] {
        let got = answer_of("SixthRow", arg);
        assert!(got.contains(want), "{arg}: {got}");
    }
}

/// A read of a waiting row's SystemRowVersion, through the variable or a FieldRef, and an Insert in another company end the batch of the
/// rows before them (RowVersionBulkFlush.al:24-37 and :49-52 of corpus PR 1831, Q2 of corpus PR 2327). Where BC's count of five stands
/// after them no cell has: each row inserted after them, until the queue is sent, is in doubt, and the older rule answers, which writes
/// here (al-runner issue 10598). A Commit sends the queue, and the rows after it are one batch again.
#[test]
fn rows_after_an_unmeasured_send_are_in_doubt() {
    let mut cases = Vec::new();
    for send in [
        "ver:S/1",
        "S/1 ver:S/2",
        "verref:S/1",
        "S/1 verref:S/2",
        "S/1 othercompany",
        "S/1 S/2 othercompany",
    ] {
        for n in [2, 3, 5] {
            for at in 0..n - 1 {
                let rows: Vec<String> = (0..n)
                    .map(|i| match i {
                        _ if i == at => "T/1".to_string(),
                        _ if i == n - 1 => "T/2".to_string(),
                        _ => format!("S/{}", 10 + i),
                    })
                    .collect();
                cases.push((format!("{send} {} findset insert transfer", rows.join(" ")), "written|"));
            }
        }
        cases.push((format!("{send} commit T/1 T/2 findset insert transfer"), SHORT));
    }
    let cases: Vec<_> = cases.iter().map(|(steps, want)| (steps.as_str(), *want)).collect();
    check(&cases);
}
