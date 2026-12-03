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

