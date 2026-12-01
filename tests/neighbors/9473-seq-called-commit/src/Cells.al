// Neighbors of fix round 5 of assumption sequence-committed-before-failure (al-testrun isolation/failed_test.rs
// committed_after_insert, measured_commit): the called-Commit() cells of corpus PR 1713, commit 73d16905c,
// SqCalledCommit.al CA-CR, and the shapes next to them. In each codeunit an earlier test makes the sequence, a test
// writes a row and fails, and the last test reads the sequence (its error text is the reading). Written for this app, no
// code copied from the corpus or from Microsoft.
table 53100 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 53101 "Z Trigger Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert()
    begin
        Commit();
    end;
}

codeunit 53100 "Z Lib"
{
    procedure Put(K: Text)
    var
        R: Record "Z Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert();
    end;

    procedure Make(N: Text)
    begin
        NumberSequence.Insert(N, 1, 1);
        NumberSequence.Next(N);
        Put(N + '-B1');
    end;

    procedure State(N: Text): Text
    begin
        if not NumberSequence.Exists(N) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(N), NumberSequence.Next(N)));
    end;

    procedure CommitNow()
    begin
        Commit();
    end;

    procedure CommitById()
    begin
        Codeunit.Run(Codeunit::"Z Local Committer");
    end;

    procedure PostById(K: Text)
    var
        R: Record "Z Row";
    begin
        R.K := CopyStr(K, 1, 30);
        Codeunit.Run(Codeunit::"Z Poster", R);
    end;

    procedure PostByVariable(K: Text)
    var
        R: Record "Z Row";
        P: Codeunit "Z Poster";
    begin
        R.K := CopyStr(K, 1, 30);
        P.Run(R);
    end;

    procedure PostGuarded(K: Text)
    var
        R: Record "Z Row";
    begin
        R.K := CopyStr(K, 1, 30);
        Commit();
        if Codeunit.Run(Codeunit::"Z Poster", R) then;
    end;

    procedure ReleaseGuarded(K: Text)
    var
        R: Record "Z Row";
    begin
        R.K := CopyStr(K, 1, 30);
        Commit();
        if Codeunit.Run(Codeunit::"Z Releaser", R) then;
    end;

    procedure PostDocument(K: Text)
    var
        R: Record "Z Row";
        P: Codeunit "Z Doc Poster";
    begin
        R.K := CopyStr(K, 1, 30);
        P.Run(R);
    end;

    procedure PostReceipt(K: Text)
    var
        R: Record "Z Row";
        P: Codeunit "Z Receipt Poster";
    begin
        R.K := CopyStr(K, 1, 30);
        P.Run(R);
    end;
}

// Commit(), the sequence named by the row's first two characters (made or stepped), a row, Commit() two calls below Code
// (as SqCalledCommitFixture.al LT SQC Poster), a row.
codeunit 53101 "Z Poster"
{
    TableNo = "Z Row";
    trigger OnRun()
    begin
        Code(Rec);
    end;

    local procedure Code(R: Record "Z Row")
    var
        L: Codeunit "Z Lib";
        N: Text;
    begin
        Commit();
        N := 'Z' + CopyStr(R.K, 1, 2);
        if not NumberSequence.Exists(N) then
            NumberSequence.Insert(N, 1, 1);
        NumberSequence.Next(N);
        L.Put(R.K);
        Finish();
        L.Put(R.K + 'X');
    end;

    local procedure Finish()
    begin
        FinishPosting();
    end;

    local procedure FinishPosting()
    begin
        Commit();
    end;
}

codeunit 53102 "Z Releaser"
{
    TableNo = "Z Row";
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        NumberSequence.Insert('Z' + CopyStr(Rec.K, 1, 2), 1, 1);
        NumberSequence.Next('Z' + CopyStr(Rec.K, 1, 2));
        L.Put(Rec.K);
    end;
}

codeunit 53103 "Z Doc Poster"
{
    TableNo = "Z Row";
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        Codeunit.Run(Codeunit::"Z Releaser", Rec);
        Commit();
        L.Put(Rec.K + 'X');
    end;
}

codeunit 53104 "Z Receipt Poster"
{
    TableNo = "Z Row";
    trigger OnRun()
    begin
        Code(Rec);
    end;

    local procedure Code(R: Record "Z Row")
    var
        P: Codeunit "Z Poster";
        L: Codeunit "Z Lib";
    begin
        Commit();
        if P.Run(R) then;
        L.Put(R.K + 'Y');
        Commit();
    end;
}

codeunit 53105 "Z Local Committer"
{
    trigger OnRun()
    begin
        CommitInLocal();
    end;

    local procedure CommitInLocal()
    begin
        Commit();
    end;
}

codeunit 53106 "Z Commit OnRun"
{
    trigger OnRun()
    begin
        Commit();
    end;
}

codeunit 53107 "Z Makes Commits"
{
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        L.Make('ZGR');
        Commit();
    end;
}

codeunit 53108 "Z Runs Committer"
{
    trigger OnRun()
    begin
        Codeunit.Run(Codeunit::"Z Local Committer");
    end;
}

codeunit 53109 "Z No OnRun"
{
    procedure Nothing()
    begin
    end;
}

codeunit 53110 "Z Commits Then Fails"
{
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        L.Make('ZFG');
        Commit();
        Error('the run fails');
    end;
}

codeunit 53111 "Z Outer Guarded"
{
    trigger OnRun()
    begin
        if Codeunit.Run(Codeunit::"Z Inner Committer") then;
    end;
}

codeunit 53112 "Z Inner Committer"
{
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        L.Make('ZNG');
        Commit();
    end;
}

codeunit 53113 "Z Trigger Inserter"
{
    trigger OnRun()
    var
        T: Record "Z Trigger Row";
    begin
        T.K := 'TT';
        T.Insert(true);
    end;
}

codeunit 53114 "Z Row Commit"
{
    TableNo = "Z Row";
    trigger OnRun()
    begin
        Commit();
    end;
}

codeunit 53117 "Z Empty"
{
    trigger OnRun()
    begin
    end;
}

codeunit 53115 "Z Pub"
{
    procedure Raise()
    begin
        OnCommitHere();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCommitHere()
    begin
    end;
}

codeunit 53116 "Z Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Z Pub", 'OnCommitHere', '', false, false)]
    local procedure CommitHere()
    begin
        Commit();
    end;
}

// CA: a Commit() in a local procedure.
codeunit 53120 "CA Local"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZCA'); CommitHere(); L.Put('CA-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCA-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCA'));
    end;

    local procedure CommitHere()
    begin
        Commit();
    end;
}

// CB: a Commit() in a method of another codeunit.
codeunit 53121 "CB Other Codeunit"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZCB'); L.CommitNow(); L.Put('CB-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCB-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCB'));
    end;
}

// CN: a Commit() two levels deep.
codeunit 53122 "CN Two Levels"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZCN'); Level1(); L.Put('CN-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCN-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCN'));
    end;

    local procedure Level1()
    begin
        Level2();
    end;

    local procedure Level2()
    begin
        Commit();
    end;
}

// CD: Codeunit.Run by id on a row, the Commit() two calls deep in the poster.
codeunit 53123 "CD Post By Id"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Post('CD-B1'); L.Put('CD-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCD-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCD'));
    end;

    local procedure Post(K: Text)
    begin
        L.PostById(K);
    end;
}

// CE: CD through a codeunit variable.
codeunit 53124 "CE Post By Variable"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Post('CE-B1');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCE-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCE'));
    end;

    local procedure Post(K: Text)
    begin
        L.PostByVariable(K);
    end;
}

// CL: Codeunit.Run by id between the insert and the Commit() in its OnRun.
codeunit 53125 "CL Run In Stretch"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZCL'); L.CommitById(); L.Put('CL-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCL-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCL'));
    end;
}

// UG: CL with the Commit() directly in the OnRun (as CR commits): depth 2 with one run frame, no cell: main's answer.
codeunit 53126 "UG Commit In OnRun"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZUG'); Codeunit.Run(Codeunit::"Z Commit OnRun");
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZUG-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZUG'));
    end;
}

// CP: the poster run guarded by id on a row.
codeunit 53127 "CP Guarded"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Post('CP-B1');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCP-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCP'));
    end;

    local procedure Post(K: Text)
    begin
        L.PostGuarded(K);
    end;
}

// GR: CP without a row, the run begun in the body itself: its Commit() at frame depth 2 and its end at 1, which no cell
// has (CP: 7 then 3).
codeunit 53128 "GR Guarded No Row"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Commit(); if Codeunit.Run(Codeunit::"Z Makes Commits") then;
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZGR-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZGR'));
    end;
}

// CQ: a guarded run inserts and writes; its own end commits.
codeunit 53129 "CQ Guarded Own Commit"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Post('CQ-B1'); L.Put('CQ-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCQ-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCQ'));
    end;

    local procedure Post(K: Text)
    begin
        L.ReleaseGuarded(K);
    end;
}

// CR: inserted in a nested unguarded run, committed in the outer OnRun.
codeunit 53130 "CR Nested Run"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Post('CR-B1');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCR-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCR'));
    end;

    local procedure Post(K: Text)
    begin
        L.PostDocument(K);
    end;
}

// CO: the poster run guarded inside an unguarded run.
codeunit 53131 "CO Guarded In Unguarded"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Post('CO-B1');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZCO-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCO'));
    end;

    local procedure Post(K: Text)
    begin
        L.PostReceipt(K);
    end;
}

// TR: two runs begun between the insert and the Commit(): no cell.
codeunit 53140 "TR Two Runs"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZTR'); Codeunit.Run(Codeunit::"Z Runs Committer");
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZTR-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZTR'));
    end;
}

// NO: a run of a codeunit without OnRun begins and ends between them: no cell.
codeunit 53141 "NO No OnRun"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZNO'); Codeunit.Run(Codeunit::"Z No OnRun"); Commit();
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZNO-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZNO'));
    end;
}

// RB: a run of a codeunit with an empty OnRun begins and ends between the insert and a Commit() of the body: no cell.
codeunit 53142 "RB Run Returns"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZRB'); Codeunit.Run(Codeunit::"Z Empty"); Commit();
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZRB-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRB'));
    end;
}

// VR: a run through a codeunit variable between them: no cell.
codeunit 53143 "VR Variable Run"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    var
        C: Codeunit "Z Local Committer";
    begin
        L.Make('ZVR'); C.Run();
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZVR-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZVR'));
    end;
}

// RR: a run by id on a row between them: no cell.
codeunit 53144 "RR Row Run"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    var
        R: Record "Z Row";
    begin
        L.Make('ZRR'); R.K := 'RR-RUN'; Codeunit.Run(Codeunit::"Z Row Commit", R);
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZRR-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRR'));
    end;
}

// FG: a guarded run that fails after its Commit(): no cell.
codeunit 53145 "FG Guarded Fails"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Commit(); if Codeunit.Run(Codeunit::"Z Commits Then Fails") then;
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZFG-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFG'));
    end;
}

// NG: a Commit() in a guarded run inside another: no cell.
codeunit 53146 "NG Nested Guarded"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        Commit(); if Codeunit.Run(Codeunit::"Z Outer Guarded") then;
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZNG-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZNG'));
    end;
}

// TT: a Commit() in a table trigger an OnRun reaches: no cell.
codeunit 53147 "TT Table Trigger"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZTT'); Codeunit.Run(Codeunit::"Z Trigger Inserter");
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZTT-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZTT'));
    end;
}

// SB: a Commit() in an event subscriber: no cell.
codeunit 53148 "SB Subscriber"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    var
        P: Codeunit "Z Pub";
    begin
        L.Make('ZSB'); P.Raise();
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZSB-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZSB'));
    end;
}

// HA: a Commit() in a MessageHandler: no cell.
codeunit 53149 "HA Handler"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    [HandlerFunctions('CommitOnMessage')]
    procedure A_Makes()
    begin
        L.Make('ZHA'); Message('commit');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZHA-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZHA'));
    end;

    [MessageHandler]
    procedure CommitOnMessage(Msg: Text[1024])
    begin
        Commit();
    end;
}

// CJ: the failed test posts again: its own Commit() keeps the number it took.
codeunit 53132 "CJ Posts Again"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Posts()
    begin
        Post('CJ-B1');
    end;

    [Test]
    procedure B_PostsFails()
    begin
        L.Put('CJ-C1');
        Post('CJ-C2');
        L.Put('CJ-C3');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCJ'));
    end;

    local procedure Post(K: Text)
    begin
        L.PostById(K);
    end;
}

// CF: the sequence made in the failed test through the poster.
codeunit 53133 "CF Posts In Failed"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Commits()
    begin
        L.Put('CF-B1');
        Commit();
    end;

    [Test]
    procedure B_PostsFails()
    begin
        L.Put('CF-C1');
        Post('CF-C2');
        L.Put('CF-C3');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZCF'));
    end;

    local procedure Post(K: Text)
    begin
        L.PostById(K);
    end;
}
