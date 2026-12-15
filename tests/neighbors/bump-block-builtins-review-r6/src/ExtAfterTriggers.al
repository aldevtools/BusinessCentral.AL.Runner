// Neighbor of the temporary row version rule (al-runner PR 10804, review round 6): the After triggers of a table extension
// (OnAfterInsert, OnAfterModify, OnAfterRename) are not measured by corpus PR 2297, so they keep main's answer: the version the
// write stamped (`up` against the version before the write). The subscriber of the same write reads the measured value
// (TempRowVersionEvents.al: 0 for a new row, `same` for a transferred one). A persistent row reads `up` in both.
table 93165 "Temp Row Version After"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 93166 "Temp Row Version After Ext" extends "Temp Row Version After"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "Temp Row Version After Log";
    begin
        Log.Ext('x-ins', Rec.SystemRowVersion);
    end;

    trigger OnAfterModify()
    var
        Log: Codeunit "Temp Row Version After Log";
    begin
        Log.Ext('x-mod', Rec.SystemRowVersion);
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "Temp Row Version After Log";
    begin
        Log.Ext('x-ren', Rec.SystemRowVersion);
    end;
}

codeunit 93165 "Temp Row Version After Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Ref: BigInteger;

    procedure Start(Reference: BigInteger)
    begin
        Ref := Reference;
        Lines := '';
    end;

    procedure Ext(What: Text; Version: BigInteger)
    begin
        Lines += ' ' + What + '=' + Tag(Version);
    end;

    procedure Sub(What: Text; Version: BigInteger)
    begin
        Lines += ' ' + What + '=' + Tag(Version);
    end;

    procedure Take(): Text
    begin
        exit(Lines);
    end;

    local procedure Tag(Version: BigInteger): Text
    begin
        if Version = 0 then
            exit('0');
        if Version = Ref then
            exit('same');
        if Version > Ref then
            exit('up');
        exit('down');
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version After", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "Temp Row Version After"; RunTrigger: Boolean)
    begin
        Sub('s-ins', Rec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version After", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "Temp Row Version After"; var xRec: Record "Temp Row Version After"; RunTrigger: Boolean)
    begin
        Sub('s-mod', Rec.SystemRowVersion);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Temp Row Version After", 'OnAfterRenameEvent', '', false, false)]
    local procedure AfterRename(var Rec: Record "Temp Row Version After"; var xRec: Record "Temp Row Version After"; RunTrigger: Boolean)
    begin
        Sub('s-ren', Rec.SystemRowVersion);
    end;
}

codeunit 93166 "Temp Row Version After Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure Ops(var Rec: Record "Temp Row Version After"; Log: Codeunit "Temp Row Version After Log"; Id: Integer)
    begin
        Rec.Id := Id;
        Rec.Insert(true);
        Rec.Name := 'm';
        Rec.Modify(true);
        Rec.Rename(Id + 1000);
    end;

    [Test]
    procedure Persistent_Control()
    var
        Db: Record "Temp Row Version After";
        Log: Codeunit "Temp Row Version After Log";
    begin
        Db.DeleteAll();
        Log.Start(0);
        Ops(Db, Log, 1);
        Check(Log.Take(), ' x-ins=up s-ins=up x-mod=up s-mod=up x-ren=up s-ren=up');
    end;

    [Test]
    procedure TempNew_ExtAfterKeepsMain()
    var
        Tmp: Record "Temp Row Version After" temporary;
        Log: Codeunit "Temp Row Version After Log";
    begin
        Log.Start(0);
        Ops(Tmp, Log, 1);
        // the extension's After triggers read main's stamp (up against 0); the subscribers read the measured 0
        Check(Log.Take(), ' x-ins=up s-ins=0 x-mod=up s-mod=0 x-ren=up s-ren=0');
    end;

    [Test]
    procedure TempTransferred_ExtAfterKeepsMain()
    var
        Db: Record "Temp Row Version After";
        Tmp: Record "Temp Row Version After" temporary;
        Log: Codeunit "Temp Row Version After Log";
    begin
        Db.DeleteAll();
        Db.Id := 50;
        Db.Insert(true);
        Db.Get(50);
        Tmp.TransferFields(Db, true);
        Log.Start(Db.SystemRowVersion);
        Ops(Tmp, Log, 51);
        Check(Log.Take(), ' x-ins=up s-ins=same x-mod=up s-mod=same x-ren=up s-ren=same');
    end;
}
