// Neighbors of the one-xRec-per-operation model (records/xrec.rs) on tables 18 and 23 of an app published as "Microsoft"
// (stand-ins for Customer and Vendor, deps/ms): the table extension's insert triggers read the record at the call, as main
// gave it. A Delete(true) reads the same one xRec; a Delete(true) of a partially loaded record keeps main's refusal
// (records/xrec.rs keeps_main_ext_xrec).
codeunit 55950 "XRNC Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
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

tableextension 55950 "XRNC Cust Ext" extends "XRNC Cust"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XRNC Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "XRNC Log";
    begin
        Log.Add('I x=' + xRec.Name);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "XRNC Log";
    begin
        Log.Add('AI x=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "XRNC Log";
    begin
        Log.Add('AD x=' + xRec.Name);
    end;
}

tableextension 55951 "XRNC Vend Ext" extends "XRNC Vend"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "XRNC Log";
    begin
        Log.Add('BI x=' + xRec.Name);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "XRNC Log";
    begin
        Log.Add('I x=' + xRec.Name);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "XRNC Log";
    begin
        Log.Add('AI x=' + xRec.Name);
    end;
}

codeunit 55951 "XRNC Tests"
{
    Subtype = Test;

    [Test]
    procedure Cust_InsertTrue_ExtTriggersReadCallerRecord()
    var
        R: Record "XRNC Cust";
        Log: Codeunit "XRNC Log";
    begin
        R.SetFilter("No.", 'XRNC*');
        R.DeleteAll(false);
        R.Reset();
        R.Init();
        R."No." := 'XRNC1';
        R.Name := 'FA';
        Log.Reset();
        R.Insert(true);
        Check(Log.Get(), 'BI x=FA;I x=FA;AI x=FA;');
    end;

    [Test]
    procedure Vend_InsertTrue_ExtTriggersReadCallerRecord()
    var
        R: Record "XRNC Vend";
        Log: Codeunit "XRNC Log";
    begin
        R.SetFilter("No.", 'XRNC*');
        R.DeleteAll(false);
        R.Reset();
        R.Init();
        R."No." := 'XRNC1';
        R.Name := 'FA';
        Log.Reset();
        R.Insert(true);
        Check(Log.Get(), 'BI x=FA;I x=FA;AI x=FA;');
    end;

    [Test]
    procedure Cust_DeleteTrue_ExtTriggerReadsCallerRecord()
    var
        R: Record "XRNC Cust";
        Log: Codeunit "XRNC Log";
    begin
        R.SetFilter("No.", 'XRNC*');
        R.DeleteAll(false);
        R.Reset();
        R.Init();
        R."No." := 'XRNC2';
        R.Name := 'FA';
        R.Insert(false);
        R.Name := 'FB';
        Log.Reset();
        R.Delete(true);
        Check(Log.Get(), 'AD x=FB;');
    end;

    [Test]
    procedure Cust_PartialDeleteTrue_KeepsMainsRefusal()
    var
        R: Record "XRNC Cust";
        Log: Codeunit "XRNC Log";
    begin
        R.SetFilter("No.", 'XRNC*');
        R.DeleteAll(false);
        R.Reset();
        R.Init();
        R."No." := 'XRNC3';
        R.Name := 'FA';
        R.Insert(false);
        Clear(R);
        R.SetLoadFields("No.");
        R.Get('XRNC3');
        Log.Reset();
        R.Delete(true);
        Check(Log.Get(), 'AD x=FA;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;
}
