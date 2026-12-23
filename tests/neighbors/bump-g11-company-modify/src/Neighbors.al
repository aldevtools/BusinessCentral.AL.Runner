// Neighbors of the Modify through a copy after ChangeCompany (corpus record/lt-blob-field-assign/BlobInsertUnloadedOrigin.al:273
// M7_ChangeCompanyModify) and of the failed Insert with an OnInsert trigger (F1_GuardedInsertThenModify, :367).
table 97980 "NB CCM Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Note; Text[100]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 97981 "NB CCM Ins Trigger"
{
    fields { field(1; "No."; Code[20]) { } field(2; Note; Text[100]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() begin Note := 'ins'; end;
}
table 97982 "NB CCM Mod Trigger"
{
    fields { field(1; "No."; Code[20]) { } field(2; Note; Text[100]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() begin Note := 'ins'; end;
    trigger OnModify() begin Note := 'mod'; end;
}

codeunit 97983 "NB CCM Tests"
{
    Subtype = Test;

    local procedure Other(): Text
    var Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        if Company.FindFirst() then exit(Company.Name);
    end;

    local procedure Seed(Name: Text)
    var R: Record "NB CCM Row";
    begin
        R.ChangeCompany(Name);
        R.DeleteAll();
        R."No." := 'SRC';
        R.Insert();
    end;

    // The pinned shape: Get of a row written in the open transaction, copy, ChangeCompany, Modify.
    [Test]
    procedure M7_Pinned()
    var Src: Record "NB CCM Row"; C: Record "NB CCM Row"; O: Text;
    begin
        O := Other();
        if O = '' then exit;
        Src."No." := 'SRC'; Src.Insert();
        Seed(O);
        Src.Get('SRC'); C := Src; C.ChangeCompany(O); C.Note := 'x';
        asserterror C.Modify();
    end;

    // Modify(true) instead of Modify(false): not pinned, main's answer.
    [Test]
    procedure M7_ModifyWithTrigger()
    var Src: Record "NB CCM Row"; C: Record "NB CCM Row"; O: Text;
    begin
        O := Other();
        if O = '' then exit;
        Src."No." := 'SRC'; Src.Insert();
        Seed(O);
        Src.Get('SRC'); C := Src; C.ChangeCompany(O); C.Note := 'x';
        C.Modify(true);
    end;

    // A Delete through the copy: not pinned, main's answer.
    [Test]
    procedure M7_Delete()
    var Src: Record "NB CCM Row"; C: Record "NB CCM Row"; O: Text;
    begin
        O := Other();
        if O = '' then exit;
        Src."No." := 'SRC'; Src.Insert();
        Seed(O);
        Src.Get('SRC'); C := Src; C.ChangeCompany(O);
        C.Delete();
    end;

    // The buffer came from a Find: not pinned, main's answer.
    [Test]
    procedure M7_FindBuffer()
    var Src: Record "NB CCM Row"; C: Record "NB CCM Row"; O: Text;
    begin
        O := Other();
        if O = '' then exit;
        Src."No." := 'SRC'; Src.Insert();
        Seed(O);
        Src.FindFirst(); C := Src; C.ChangeCompany(O); C.Note := 'x';
        C.Modify();
    end;

    // No ChangeCompany: the stale rule of main.
    [Test]
    procedure M7_SameCompany()
    var Src: Record "NB CCM Row"; C: Record "NB CCM Row";
    begin
        Src."No." := 'SRC'; Src.Insert();
        Src.Get('SRC'); C := Src; C.Note := 'x';
        C.Modify();
    end;

    // The pinned shape after a Commit: the version was read before it, not in the open transaction.
    [Test]
    procedure M7_AfterCommit()
    var Src: Record "NB CCM Row"; C: Record "NB CCM Row"; O: Text;
    begin
        O := Other();
        if O = '' then exit;
        Src."No." := 'SRC'; Src.Insert();
        Seed(O);
        Src.Get('SRC'); C := Src; Commit(); C.ChangeCompany(O); C.Note := 'x';
        C.Modify();
    end;

    // F1: a table with an OnInsert trigger (served).
    [Test]
    procedure F1_InsertTrigger()
    var Src: Record "NB CCM Ins Trigger"; C: Record "NB CCM Ins Trigger";
    begin
        Src."No." := 'SRC'; Src.Insert();
        Src."No." := 'OTHER'; Src.Insert();
        Src.Get('SRC'); C := Src; C."No." := 'OTHER';
        if C.Insert() then Error('insert');
        C.Modify();
    end;

    // F1 on a table that also has an OnModify trigger: stays refused.
    [Test]
    procedure F1_ModifyTrigger()
    var Src: Record "NB CCM Mod Trigger"; C: Record "NB CCM Mod Trigger";
    begin
        Src."No." := 'SRC'; Src.Insert();
        Src."No." := 'OTHER'; Src.Insert();
        Src.Get('SRC'); C := Src; C."No." := 'OTHER';
        if C.Insert() then Error('insert');
        C.Modify();
    end;
}
