// Neighbors of the own-code gate of records/xrec.rs xrec_for_table_call: a procedure of the table called on Rec (`Rec.Proc()`)
// while an Insert, Modify, Delete or Rename runs on the record. Pinned only through a local procedure of the table's OnInsert,
// OnModify or OnDelete (record/validate/XRecTableProcThroughCodeunit.al:104-124, OnModify_RecProc :607), where main's
// running_call_xrec.rs answers. Every other call keeps main's answer; a table extension's insert trigger shares the
// operation's xRec under xrec-one-per-operation.
table 55980 "XROC Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnInsert()
    begin
        Dispatch('ins');
    end;

    trigger OnModify()
    begin
        Dispatch('mod');
    end;

    trigger OnDelete()
    begin
        Dispatch('del');
    end;

    trigger OnRename()
    begin
        Dispatch('ren');
    end;

    local procedure Dispatch(Prefix: Text)
    var
        Log: Codeunit "XROC Log";
        Other: Record "XROC Row";
    begin
        if not Log.Mode().StartsWith(Prefix + '-') then
            exit;
        Log.Add('T x=' + Format(xRec.Value));
        case Log.Mode() of
            Prefix + '-local':
                RunLocal();
            Prefix + '-straight':
                Rec.ProcRead('S');
            Prefix + '-nested':
                Rec.ProcNested();
            Prefix + '-other':
                begin
                    Other := Rec;
                    Other.ProcRead('O');
                end;
            Prefix + '-assign':
                begin
                    RunAssign();
                    Log.Add('T after x=' + Format(xRec.Value));
                end;
        end;
    end;

    local procedure RunLocal()
    begin
        Rec.ProcRead('R');
    end;

    local procedure RunAssign()
    begin
        Rec.ProcAssign();
    end;

    procedure ProcRead(Tag: Text)
    var
        Log: Codeunit "XROC Log";
    begin
        Log.Add(Tag + ' x=' + Format(xRec.Value));
    end;

    procedure ProcNested()
    begin
        Rec.ProcRead('N');
    end;

    procedure ProcAssign()
    var
        Log: Codeunit "XROC Log";
    begin
        Log.Add('A x=' + Format(xRec.Value));
        xRec.Value := 99;
    end;
}

tableextension 55981 "XROC Row Ext" extends "XROC Row"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XROC Log";
    begin
        if Log.Mode() = 'ext-ins' then
            ExtRead();
    end;

    local procedure ExtRead()
    begin
        Rec.ProcRead('E');
    end;
}

codeunit 55982 "XROC Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;
}

codeunit 55983 "XROC Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XROC Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModify(var Rec: Record "XROC Row"; var xRec: Record "XROC Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "XROC Log";
    begin
        if Log.Mode() = 'sub-mod' then
            Rec.ProcRead('B');
    end;
}

// Each test ends in an error that carries the log, so the outcome compares the values each site read.
codeunit 55984 "XROC Tests"
{
    Subtype = Test;

    local procedure Stored(var R: Record "XROC Row")
    var
        Log: Codeunit "XROC Log";
    begin
        Log.Reset('');
        R.DeleteAll(false);
        R.Init();
        R."No." := 'A';
        R.Value := 10;
        R.Insert(false);
        R.Get('A');
        R.Value := 15;
    end;

    local procedure Run(Mode: Text; Op: Text)
    var
        R: Record "XROC Row";
        Log: Codeunit "XROC Log";
    begin
        Stored(R);
        Log.Reset(Mode);
        case Op of
            'ins':
                begin
                    R."No." := 'B';
                    R.Insert(true);
                end;
            'mod':
                R.Modify(true);
            'del':
                R.Delete(true);
            'ren':
                R.Rename('C');
        end;
        Error('log %1', Log.Get());
    end;

    [Test]
    procedure OnModify_LocalProc_RecProc_KeepsMain()
    begin
        Run('mod-local', 'mod');
    end;

    [Test]
    procedure OnInsert_LocalProc_RecProc_KeepsMain()
    begin
        Run('ins-local', 'ins');
    end;

    [Test]
    procedure OnDelete_LocalProc_RecProc_KeepsMain()
    begin
        Run('del-local', 'del');
    end;

    [Test]
    procedure OnModify_RecProcStraight_KeepsMain()
    begin
        Run('mod-straight', 'mod');
    end;

    [Test]
    procedure OnInsert_RecProcStraight_KeepsMain()
    begin
        Run('ins-straight', 'ins');
    end;

    [Test]
    procedure OnDelete_RecProcStraight_KeepsMain()
    begin
        Run('del-straight', 'del');
    end;

    [Test]
    procedure OnRename_RecProcStraight_KeepsMain()
    begin
        Run('ren-straight', 'ren');
    end;

    [Test]
    procedure OnRename_LocalProc_RecProc_KeepsMain()
    begin
        Run('ren-local', 'ren');
    end;

    [Test]
    procedure OnModify_NestedRecProc_KeepsMain()
    begin
        Run('mod-nested', 'mod');
    end;

    [Test]
    procedure OnModify_ProcOnOtherVariable_KeepsMain()
    begin
        Run('mod-other', 'mod');
    end;

    [Test]
    procedure OnModify_LocalProc_RecProcAssigns_KeepsMain()
    begin
        Run('mod-assign', 'mod');
    end;

    [Test]
    procedure OnBeforeModifyEvent_SubscriberRecProc_KeepsMain()
    begin
        Run('sub-mod', 'mod');
    end;

    [Test]
    procedure ExtOnBeforeInsert_LocalProc_RecProc()
    begin
        Run('ext-ins', 'ins');
    end;
}
