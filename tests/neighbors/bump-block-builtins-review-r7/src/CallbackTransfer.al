// Neighbor app (al-runner PR 10804, review round 8): the version a table extension body, an OnAfter subscriber and the caller read
// when the extension trigger first loads another row into Rec (or a second buffer) of the shared temporary table.
// Variants: 0 no reload, 1 same key through a second buffer (Copy(Rec, true) + Get), 2 same key into Rec, 3 other key into Rec.
// Tags: `0` zero, `A` the version of the row that was transferred into the target, `B` the version of the other row, `?` any other.
// Row 50 (version A) and row 52 (version B) are database rows; the shared temporary table holds a transferred copy of row 52.
table 50174 "RV8 Row"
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

tableextension 50175 "RV8 Row Ext" extends "RV8 Row"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "RV8 Log";
    begin
        Log.Callback('x-ins', Rec);
    end;

    trigger OnAfterModify()
    var
        Log: Codeunit "RV8 Log";
    begin
        Log.Callback('x-mod', Rec);
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "RV8 Log";
    begin
        Log.Callback('x-ren', Rec);
    end;
}

codeunit 50176 "RV8 Log"
{
    SingleInstance = true;

    var
        Line: Text;
        RefA: BigInteger;
        RefB: BigInteger;
        Mode: Integer;
        Variant: Integer;
        OtherId: Integer;

    /// Mode 1: versions after the reload variant. Mode 2: the FieldError texts, a version equal to RefA is tagged `same`.
    procedure Start(NewMode: Integer; NewVariant: Integer; A: BigInteger; B: BigInteger; Other: Integer)
    begin
        Mode := NewMode;
        Variant := NewVariant;
        RefA := A;
        RefB := B;
        OtherId := Other;
    end;

    procedure Take(): Text
    var
        Out: Text;
    begin
        Out := Line;
        Line := '';
        Mode := 0;
        exit(Out);
    end;

    local procedure Tag(Version: BigInteger): Text
    begin
        if Version = 0 then
            exit('0');
        if Version = RefA then
            exit('A');
        if Version = RefB then
            exit('B');
        exit('?');
    end;

    /// Ends one logged write: a separator, and no more logging until the next Start.
    procedure Separate()
    begin
        Line += ' |';
        Mode := 0;
    end;

    procedure Note(What: Text; Version: BigInteger)
    begin
        Line += ' ' + What + '=' + Tag(Version);
    end;

    [TryFunction]
    local procedure TryFieldError(var Rec: Record "RV8 Row")
    begin
        Rec.FieldError(SystemRowVersion);
    end;

    [TryFunction]
    local procedure TryRefFieldError(var Rec: Record "RV8 Row")
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        RecRef.Field(Rec.FieldNo(SystemRowVersion)).FieldError();
    end;

    local procedure ErrorText(var Rec: Record "RV8 Row"): Text
    var
        Text: Text;
    begin
        Text := GetLastErrorText();
        if Rec.SystemRowVersion <> 0 then
            Text := Text.Replace(Format(Rec.SystemRowVersion), '<' + Tag(Rec.SystemRowVersion) + '>');
        exit(Text);
    end;

    procedure Errors(What: Text; var Rec: Record "RV8 Row")
    begin
        if not TryFieldError(Rec) then
            Line += ' ' + What + '=[' + ErrorText(Rec) + ']';
        if not TryRefFieldError(Rec) then
            Line += '[' + ErrorText(Rec) + ']';
    end;

    procedure Callback(What: Text; var Rec: Record "RV8 Row")
    var
        Shared: Record "RV8 Row" temporary;
    begin
        case Mode of
            1:
                begin
                    case Variant of
                        1:
                            begin
                                Shared.Copy(Rec, true);
                                Shared.Get(Rec.Id);
                                Note(What + '~', Shared.SystemRowVersion);
                            end;
                        2:
                            Rec.Get(Rec.Id);
                        3:
                            Rec.Get(OtherId);
                    end;
                    Note(What, Rec.SystemRowVersion);
                end;
            2:
                Errors(What, Rec);
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RV8 Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "RV8 Row"; RunTrigger: Boolean)
    begin
        Subscribe('s-ins', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RV8 Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "RV8 Row"; var xRec: Record "RV8 Row"; RunTrigger: Boolean)
    begin
        Subscribe('s-mod', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RV8 Row", 'OnAfterRenameEvent', '', false, false)]
    local procedure AfterRename(var Rec: Record "RV8 Row"; var xRec: Record "RV8 Row"; RunTrigger: Boolean)
    begin
        Subscribe('s-ren', Rec);
    end;

    local procedure Subscribe(What: Text; var Rec: Record "RV8 Row")
    begin
        case Mode of
            1:
                Note(What, Rec.SystemRowVersion);
            2:
                Errors(What, Rec);
        end;
    end;
}

codeunit 50177 "RV8 Callback Transfer"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RV8 Log";
        VersionA: BigInteger;
        VersionB: BigInteger;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure MakeDb(var DbA: Record "RV8 Row"; var DbB: Record "RV8 Row")
    begin
        DbA.DeleteAll();
        DbA.Id := 50;
        DbA.Insert();
        DbB.Id := 52;
        DbB.Insert();
        DbA.Get(50);
        DbB.Get(52);
        VersionA := DbA.SystemRowVersion;
        VersionB := DbB.SystemRowVersion;
    end;

    /// Op 1 Insert, 2 Modify, 3 Rename of the row 60 in Target (a temporary record that shares its table with the
    /// transferred row 52, or a database record). Mode as of Log.Start.
    local procedure Write(var Target: Record "RV8 Row"; Op: Integer; Mode: Integer; Variant: Integer; Tag: Text)
    begin
        Target.Id := 60;
        if Op > 1 then
            Target.Insert();
        Log.Start(Mode, Variant, VersionA, VersionB, 52);
        case Op of
            1:
                Target.Insert(true);
            2:
                begin
                    Target.Name := 'm';
                    Target.Modify(true);
                end;
            3:
                Target.Rename(61);
        end;
        if Mode = 1 then
            Log.Note(Tag, Target.SystemRowVersion)
        else
            Log.Errors(Tag, Target);
        Log.Separate();
    end;

    /// Kind 1 fresh temporary row, 2 temporary row transferred from row 50, 3 database row.
    local procedure Run(Kind: Integer; Mode: Integer; Variant: Integer; FirstOp: Integer; LastOp: Integer)
    var
        Op: Integer;
    begin
        for Op := FirstOp to LastOp do
            Phase(Op, Kind, Mode, Variant);
    end;

    local procedure Phase(Op: Integer; Kind: Integer; Mode: Integer; Variant: Integer)
    var
        DbA: Record "RV8 Row";
        DbB: Record "RV8 Row";
        Db: Record "RV8 Row";
        Other: Record "RV8 Row" temporary;
        Tmp: Record "RV8 Row" temporary;
        Tag: Text;
    begin
        MakeDb(DbA, DbB);
        Tag := 'c-' + SelectStr(Op, 'ins,mod,ren');
        if Kind = 3 then begin
            Db.DeleteAll();
            Write(Db, Op, Mode, Variant, Tag);
            exit;
        end;
        Other.Copy(Tmp, true);
        Other.TransferFields(DbB, true);
        Other.Id := 52;
        Other.Insert();
        if Kind = 2 then
            Tmp.TransferFields(DbA, true);
        Write(Tmp, Op, Mode, Variant, Tag);
    end;

    [Test]
    procedure Fresh_V0()
    begin
        Run(1, 1, 0, 1, 3);
        Check(' x-ins=0 s-ins=0 c-ins=0 | x-mod=0 s-mod=0 c-mod=0 | x-ren=0 s-ren=0 c-ren=0 |');
    end;

    [Test]
    procedure Fresh_V1()
    begin
        Run(1, 1, 1, 1, 3);
        Check(' x-ins~=0 x-ins=0 s-ins=0 c-ins=0 | x-mod~=0 x-mod=0 s-mod=0 c-mod=0 | x-ren~=0 x-ren=0 s-ren=0 c-ren=0 |');
    end;

    [Test]
    procedure Fresh_V2()
    begin
        Run(1, 1, 2, 1, 3);
        Check(' x-ins=0 s-ins=0 c-ins=0 | x-mod=0 s-mod=0 c-mod=0 | x-ren=0 s-ren=0 c-ren=0 |');
    end;

    [Test]
    procedure Fresh_V3()
    begin
        Run(1, 1, 3, 1, 3);
        Check(' x-ins=B s-ins=B c-ins=B | x-mod=B s-mod=B c-mod=B | x-ren=B s-ren=B c-ren=B |');
    end;

    [Test]
    procedure Transferred_V0()
    begin
        Run(2, 1, 0, 1, 3);
        Check(' x-ins=A s-ins=A c-ins=A | x-mod=A s-mod=A c-mod=A | x-ren=A s-ren=A c-ren=A |');
    end;

    [Test]
    procedure Transferred_V1()
    begin
        Run(2, 1, 1, 1, 3);
        Check(' x-ins~=A x-ins=A s-ins=A c-ins=A | x-mod~=A x-mod=A s-mod=A c-mod=A | x-ren~=A x-ren=A s-ren=A c-ren=A |');
    end;

    [Test]
    procedure Transferred_V2()
    begin
        Run(2, 1, 2, 1, 3);
        Check(' x-ins=A s-ins=A c-ins=A | x-mod=A s-mod=A c-mod=A | x-ren=A s-ren=A c-ren=A |');
    end;

    [Test]
    procedure Transferred_V3()
    begin
        Run(2, 1, 3, 1, 3);
        Check(' x-ins=B s-ins=B c-ins=B | x-mod=B s-mod=B c-mod=B | x-ren=B s-ren=B c-ren=B |');
    end;

    [Test]
    procedure Errors_Fresh()
    begin
        Run(1, 2, 0, 1, 3);
        Check(' x-ins=[timestamp must not be 0 in RV8 Row Id=''60''.][timestamp must not be 0 in RV8 Row Id=''60''.] s-ins=[timestamp must not be 0 in RV8 Row Id=''60''.][timestamp must not be 0 in RV8 Row Id=''60''.] c-ins=[timestamp must not be 0 in RV8 Row Id=''60''.][timestamp must not be 0 in RV8 Row Id=''60''.] | x-mod=[timestamp must not be 0 in RV8 Row Id=''60''.][timestamp must not be 0 in RV8 Row Id=''60''.] s-mod=[timestamp must not be 0 in RV8 Row Id=''60''.][timestamp must not be 0 in RV8 Row Id=''60''.] c-mod=[timestamp must not be 0 in RV8 Row Id=''60''.][timestamp must not be 0 in RV8 Row Id=''60''.] | x-ren=[timestamp must not be 0 in RV8 Row Id=''61''.][timestamp must not be 0 in RV8 Row Id=''61''.] s-ren=[timestamp must not be 0 in RV8 Row Id=''61''.][timestamp must not be 0 in RV8 Row Id=''61''.] c-ren=[timestamp must not be 0 in RV8 Row Id=''61''.][timestamp must not be 0 in RV8 Row Id=''61''.] |');
    end;

    [Test]
    procedure Errors_Transferred()
    begin
        Run(2, 2, 0, 1, 3);
        Check(' x-ins=[timestamp must not be <A> in RV8 Row Id=''60''.][timestamp must not be <A> in RV8 Row Id=''60''.] s-ins=[timestamp must not be <A> in RV8 Row Id=''60''.][timestamp must not be <A> in RV8 Row Id=''60''.] c-ins=[timestamp must not be <A> in RV8 Row Id=''60''.][timestamp must not be <A> in RV8 Row Id=''60''.] | x-mod=[timestamp must not be <A> in RV8 Row Id=''60''.][timestamp must not be <A> in RV8 Row Id=''60''.] s-mod=[timestamp must not be <A> in RV8 Row Id=''60''.][timestamp must not be <A> in RV8 Row Id=''60''.] c-mod=[timestamp must not be <A> in RV8 Row Id=''60''.][timestamp must not be <A> in RV8 Row Id=''60''.] | x-ren=[timestamp must not be <A> in RV8 Row Id=''61''.][timestamp must not be <A> in RV8 Row Id=''61''.] s-ren=[timestamp must not be <A> in RV8 Row Id=''61''.][timestamp must not be <A> in RV8 Row Id=''61''.] c-ren=[timestamp must not be <A> in RV8 Row Id=''61''.][timestamp must not be <A> in RV8 Row Id=''61''.] |');
    end;

    [Test]
    procedure Errors_Database_Insert()
    begin
        Run(3, 2, 0, 1, 1);
        Check(' x-ins=[timestamp must not be 9223372036854775807 in RV8 Row Id=''60''.][timestamp must not be <?> in RV8 Row Id=''60''.] s-ins=[timestamp must not be <?> in RV8 Row Id=''60''.][timestamp must not be <?> in RV8 Row Id=''60''.] c-ins=[timestamp must not be <?> in RV8 Row Id=''60''.][timestamp must not be <?> in RV8 Row Id=''60''.] |');
    end;

    [Test]
    procedure Errors_Database_ModifyRename()
    begin
        Run(3, 2, 0, 2, 3);
        Check(' x-mod=[timestamp must not be <?> in RV8 Row Id=''60''.][timestamp must not be <?> in RV8 Row Id=''60''.] s-mod=[timestamp must not be <?> in RV8 Row Id=''60''.][timestamp must not be <?> in RV8 Row Id=''60''.] c-mod=[timestamp must not be <?> in RV8 Row Id=''60''.][timestamp must not be <?> in RV8 Row Id=''60''.] | x-ren=[timestamp must not be <?> in RV8 Row Id=''61''.][timestamp must not be <?> in RV8 Row Id=''61''.] s-ren=[timestamp must not be <?> in RV8 Row Id=''61''.][timestamp must not be <?> in RV8 Row Id=''61''.] c-ren=[timestamp must not be <?> in RV8 Row Id=''61''.][timestamp must not be <?> in RV8 Row Id=''61''.] |');
    end;
}
