// Neighbors of the flag rule of records/insert_delete_xrec.rs: a measured call whose extension triggers do not read xRec
// flags only when the table's own trigger gets an xRec that differs from main's (an OnBefore...Event subscriber wrote Rec).
table 50938 "NXI Quiet"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnInsert()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('T.OnInsert x=' + xRec.Name);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('T.OnDelete x=' + xRec.Name);
    end;
}

tableextension 50939 "NXI Quiet Ext" extends "NXI Quiet"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('E.OnBeforeInsert');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('E.OnBeforeDelete');
    end;

    // The other four triggers, declared as every extension of corpus PR 1794 declares them.
    trigger OnInsert()
    begin
    end;

    trigger OnAfterInsert()
    begin
    end;

    trigger OnDelete()
    begin
    end;

    trigger OnAfterDelete()
    begin
    end;
}

codeunit 50940 "NXI Quiet Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"NXI Quiet", 'OnBeforeInsertEvent', '', false, false)]
    local procedure QuietBeforeInsert(var Rec: Record "NXI Quiet"; RunTrigger: Boolean)
    var
        Log: Codeunit "NXI Log";
    begin
        if Log.GetMode() = 'quietwrite' then
            Rec.Name := 'SUBW';
    end;
}

codeunit 50941 "NXI Quiet_SameAsMain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    [Test]
    procedure Quiet_SameAsMain()
    var
        Row: Record "NXI Quiet";
    begin
        // The table's xRec is the record at the call, as main gives it: no flag.
        Log.Reset('');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        Row.Delete(true);
        if Log.Get() <> 'E.OnBeforeInsert|T.OnInsert x=A|E.OnBeforeDelete|T.OnDelete x=A|' then
            Error('log: %1', Log.Get());
    end;
}

codeunit 50942 "NXI Quiet_SubscriberWrite"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    [Test]
    procedure Quiet_SubscriberWrite()
    var
        Row: Record "NXI Quiet";
    begin
        // The subscriber's write does not reach the table's xRec (corpus PR 1794, XRecInsDelTests.al:694).
        Log.Reset('quietwrite');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        if Log.Get() <> 'E.OnBeforeInsert|T.OnInsert x=A|' then
            Error('log: %1', Log.Get());
    end;
}

// An extension without an OnBefore... trigger: main answers the table's xRec unflagged, and so does the call while the
// served xRec is that one.
table 50943 "NXI Calm"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnInsert()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('T.OnInsert x=' + xRec.Name);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('T.OnDelete x=' + xRec.Name);
    end;
}

tableextension 50944 "NXI Calm Ext" extends "NXI Calm"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXI Log";
    begin
        Log.Add('E.OnAfterInsert');
    end;
}

codeunit 50945 "NXI Calm_SameAsMain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    [Test]
    procedure Calm_SameAsMain()
    var
        Row: Record "NXI Calm";
    begin
        Log.Reset('');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        Row.Delete(true);
        if Log.Get() <> 'T.OnInsert x=A|E.OnAfterInsert|T.OnDelete x=A|' then
            Error('log: %1', Log.Get());
    end;
}
