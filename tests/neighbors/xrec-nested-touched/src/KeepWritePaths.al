// Neighbor rows of a Modify(true) before the row is written that does not run on the inserting Rec itself (a RecordRef, a
// Variant copy): they raise the SystemId error as one on Rec does (xrec-copy-at-call, corpus PR 2555 SidBuffer_*,
// SidMatrix_*). And an Insert through a RecordRef taken from a read record, where the Modify runs on Rec (SidHeld_RefTab).
table 50140 "XWP Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50141 "XWP Setup"
{
    SingleInstance = true;

    var
        AMode: Integer;

    procedure Arm(NewMode: Integer)
    begin
        AMode := NewMode;
    end;

    procedure Mode(): Integer
    begin
        exit(AMode);
    end;
}

codeunit 50142 "XWP Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"XWP Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertEvent(var Rec: Record "XWP Row"; RunTrigger: Boolean)
    var
        Setup: Codeunit "XWP Setup";
        Copy: Record "XWP Row";
        Ref: RecordRef;
        Holder: Variant;
    begin
        case Setup.Mode() of
            1:
                begin
                    Ref.GetTable(Rec);
                    Ref.Modify(true);
                end;
            2:
                begin
                    Holder := Rec;
                    Copy := Holder;
                    Copy.Modify(true);
                end;
            3:
                Rec.Modify(true);
        end;
    end;
}

codeunit 50143 "XWP Tests"
{
    Subtype = Test;

    local procedure Prepare(var Row: Record "XWP Row")
    var
        Setup: Codeunit "XWP Setup";
    begin
        Setup.Arm(0);
        Row.DeleteAll();
        Row.K := 'OUT';
        Row.Insert();
        Row.Get('OUT');
        Row.K := 'NEW';
    end;

    [Test]
    procedure Keep_RecordRef_ModifyTrue()
    var
        Row: Record "XWP Row";
        Setup: Codeunit "XWP Setup";
    begin
        Prepare(Row);
        Setup.Arm(1);
        asserterror Row.Insert(true);
        Error('OBS %1', GetLastErrorText());
    end;

    [Test]
    procedure Keep_VariantCopy_ModifyTrue()
    var
        Row: Record "XWP Row";
        Setup: Codeunit "XWP Setup";
    begin
        Prepare(Row);
        Setup.Arm(2);
        asserterror Row.Insert(true);
        Error('OBS %1', GetLastErrorText());
    end;

    [Test]
    procedure OuterRecordRefInsert_ModifyTrue_SystemId()
    var
        Row: Record "XWP Row";
        Setup: Codeunit "XWP Setup";
        Ref: RecordRef;
    begin
        Prepare(Row);
        Ref.GetTable(Row);
        Setup.Arm(3);
        asserterror Ref.Insert(true);
        if StrPos(GetLastErrorText(), 'SystemId') = 0 then
            Error('OBS %1', GetLastErrorText());
    end;
}
