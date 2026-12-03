tableextension 51770 "NXS T One 1" extends "NXS A One"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

tableextension 51771 "NXS T One 2" extends "NXS A One"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

tableextension 51772 "NXS T Two" extends "NXS A Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

tableextension 51773 "NXS T Five" extends "NXS A Five"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

codeunit 51780 "NXS One Tests"
{
    Subtype = Test;

    [Test]
    procedure TableInDepTwoTestAppExtensions()
    var
        R: Record "NXS A One";
        Log: Codeunit "NXS Log";
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Name := 'm';
        R.Insert(true);
        if Log.Get() <> 'm+m' then
            Error('log %1, want m+m', Log.Get());
    end;
}

codeunit 51781 "NXS Two Tests"
{
    Subtype = Test;

    [Test]
    procedure TableInDepTwoInBOneInTestApp()
    var
        R: Record "NXS A Two";
        Log: Codeunit "NXS Log";
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Name := 'm';
        R.Insert(true);
        if Log.Get() <> 'm+m+m' then
            Error('log %1, want m+m+m', Log.Get());
    end;
}

codeunit 51782 "NXS Five Tests"
{
    Subtype = Test;

    [Test]
    procedure TableInDepOneExtInFiveApps()
    var
        R: Record "NXS A Five";
        Log: Codeunit "NXS Log";
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Name := 'm';
        R.Insert(true);
        if Log.Get() <> 'm+m+m+m+m' then
            Error('log %1, want m+m+m+m+m', Log.Get());
    end;
}

codeunit 51783 "NXS Own Tests"
{
    Subtype = Test;

    [Test]
    procedure TableInDepExtInOwnAppAndInB()
    var
        R: Record "NXS A Own";
        Log: Codeunit "NXS Log";
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Name := 'm';
        R.Insert(true);
        if Log.Get() <> 'm+m' then
            Error('log %1, want m+m', Log.Get());
    end;
}


// Review round 2 of runner PR 10203 (H1): the same-app order of the extensions whose OnInsert holds code, next to
// extensions with an empty OnInsert. Five extensions; 51775 "NXS TS B" and 51776 "NXS TS A" (names reversed to ids) hold
// code, 51777 and 51778 declare an empty OnInsert, 51779 declares none. Id order is the order of assumption
// same-app-table-ext-order-by-id.

table 51774 "NXS T Same"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 51775 "NXS TS B" extends "NXS T Same"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add('B' + xRec.Name);
    end;
}

tableextension 51776 "NXS TS A" extends "NXS T Same"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add('A' + xRec.Name);
    end;
}

tableextension 51777 "NXS TS Empty 1" extends "NXS T Same"
{
    trigger OnInsert()
    begin
    end;
}

tableextension 51778 "NXS TS Empty 2" extends "NXS T Same"
{
    trigger OnInsert()
    begin
    end;
}

tableextension 51779 "NXS TS None" extends "NXS T Same"
{
    fields
    {
        field(51779; "NXS TS None Field"; Integer) { }
    }
}

codeunit 51784 "NXS Same Tests"
{
    Subtype = Test;

    [Test]
    procedure FiveExtsTwoWithCodeTwoEmpty()
    var
        R: Record "NXS T Same";
        Log: Codeunit "NXS Log";
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Name := 'm';
        R.Insert(true);
        if Log.Get() <> 'Bm+Am' then
            Error('log %1, want Bm+Am', Log.Get());
    end;
}

// The same two code extensions on a table of XApp A, next to an empty OnInsert of app B (51791 "NXS B Mixed
// Empty") and two extensions of the test app that declare no OnInsert: five extensions in total.

tableextension 51785 "NXS TM B" extends "NXS A Mixed"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add('B' + xRec.Name);
    end;
}

tableextension 51786 "NXS TM A" extends "NXS A Mixed"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add('A' + xRec.Name);
    end;
}

tableextension 51787 "NXS TM None 1" extends "NXS A Mixed"
{
    fields
    {
        field(51787; "NXS TM None 1 Field"; Integer) { }
    }
}

tableextension 51788 "NXS TM None 2" extends "NXS A Mixed"
{
    fields
    {
        field(51788; "NXS TM None 2 Field"; Integer) { }
    }
}

codeunit 51789 "NXS Mixed Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoCodeExtsAndEmptyExtInOtherApp()
    var
        R: Record "NXS A Mixed";
        Log: Codeunit "NXS Log";
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Name := 'm';
        R.Insert(true);
        if Log.Get() <> 'Bm+Am' then
            Error('log %1, want Bm+Am', Log.Get());
    end;
}

// Two extensions of one app declare OnModify, names reversed to ids; only one holds code. Main flags
// same-app-table-ext-order-by-id from both declaring extensions, and head keeps that flag (no cell measures that an
// empty body shows no order); review of PR 10203 r2, H1. Same result on main and head: no entry.

table 51792 "NXS T One Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 51793 "NXS TOC B" extends "NXS T One Code"
{
    trigger OnModify()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add('B' + Rec.Name);
    end;
}

tableextension 51794 "NXS TOC A" extends "NXS T One Code"
{
    trigger OnModify()
    begin
    end;
}

codeunit 51795 "NXS One Code Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoDeclareOnModifyOneWithCode()
    var
        R: Record "NXS T One Code";
        Log: Codeunit "NXS Log";
    begin
        Log.Reset();
        R.DeleteAll();
        R."No." := 'A';
        R.Insert();
        R.Name := 'm';
        R.Modify(true);
        if Log.Get() <> 'Bm' then
            Error('log %1, want Bm', Log.Get());
    end;
}
