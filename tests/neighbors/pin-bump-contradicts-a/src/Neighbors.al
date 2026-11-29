// Neighbors of three pinned behaviors (pin bump group "contradicts", part A):
// 1. Insert and Modify of a temporary record whose buffer holds SystemRowVersion 0 leave it 0 (RecordPathsUnpinned.al:498,
//    FvcTimestampField.al:264). Neighbors: a temporary buffer copied from a database row, a temporary Rename, a database Insert.
// 2. Record.Relation raises NoRelationship for an unmatched conditional relation and a field without one
//    (FieldRelationFieldNoReaders.al:462, :479). Neighbors: a table or field with a Caption (refused), a matched branch,
//    a system field.
// 3. Modify() of a := copy moved by ChangeCompany onto the other company's row raises DB:RecordChanged
//    (BlobInsertUnloadedOrigin.al:273). Neighbors: Modify(true), the read variable itself, a RecordRef, Delete, a table with
//    an OnModify trigger, the Boolean form.
enum 50960 "PCA Kind" { Extensible = false; value(0; A) { } value(1; B) { } }

table 50960 "PCA Target"
{
    fields { field(1; Id; Code[20]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50961 "PCA Row"
{
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Kind; Enum "PCA Kind") { }
        field(3; Cond; Code[20]) { TableRelation = if (Kind = const(A)) "PCA Target"; }
        field(4; Plain; Code[20]) { }
        field(5; Note; Text[50]) { }
        field(6; CondCap; Code[20]) { Caption = 'Conditional Caption'; TableRelation = if (Kind = const(A)) "PCA Target"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50962 "PCA Captioned"
{
    Caption = 'PCA Captioned Table';
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Kind; Enum "PCA Kind") { }
        field(3; Cond; Code[20]) { TableRelation = if (Kind = const(A)) "PCA Target"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50963 "PCA Trigger Row"
{
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Note; Text[50]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnModify()
    begin
    end;
}

codeunit 50964 "PCA Timestamp Tests"
{
    Subtype = Test;

    [Test]
    procedure Temp_Insert_Modify_ReadZero()
    var
        T: Record "PCA Row" temporary;
    begin
        T.Id := 'T1';
        T.Insert();
        if T.SystemRowVersion <> 0 then Error('insert %1', T.SystemRowVersion);
        T.Note := 'x';
        T.Modify();
        if T.SystemRowVersion <> 0 then Error('modify %1', T.SystemRowVersion);
    end;

    [Test]
    procedure TempRef_Field0_ReadsZero()
    var
        R: RecordRef;
    begin
        R.Open(Database::"PCA Row", true);
        R.Field(1).Value := 'T1';
        R.Insert();
        R.FindFirst();
        if Format(R.Field(0).Value) <> '0' then Error('field 0 %1', R.Field(0).Value);
    end;

    [Test]
    procedure Temp_CopyOfDatabaseRow_Insert()
    var
        D: Record "PCA Row";
        T: Record "PCA Row" temporary;
    begin
        D.Id := 'D1';
        D.Insert();
        D.Get('D1');
        T := D;
        T.Insert();
        Error('copy insert newer: %1', T.SystemRowVersion > D.SystemRowVersion);
    end;

    [Test]
    procedure Temp_Rename_AfterInsert()
    var
        T: Record "PCA Row" temporary;
    begin
        T.Id := 'T1';
        T.Insert();
        T.Rename('T2');
        Error('rename nonzero: %1', T.SystemRowVersion <> 0);
    end;

    [Test]
    procedure Database_Insert_NonZero()
    var
        D: Record "PCA Row";
    begin
        D.Id := 'D2';
        D.Insert();
        Error('database nonzero: %1', D.SystemRowVersion <> 0);
    end;
}

codeunit 50965 "PCA Relation Tests"
{
    Subtype = Test;

    [Test]
    procedure Relation_Unmatched()
    var
        R: Record "PCA Row";
        N: Integer;
    begin
        R.Kind := R.Kind::B;
        asserterror N := R.Relation(R.Cond);
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure Relation_NoRelation()
    var
        R: Record "PCA Row";
        N: Integer;
    begin
        asserterror N := R.Relation(R.Plain);
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure Relation_TempGet_Unmatched()
    var
        T: Record "PCA Row" temporary;
        N: Integer;
    begin
        T.Id := 'T1';
        T.Kind := T.Kind::B;
        T.Insert();
        T.Get('T1');
        asserterror N := T.Relation(T.Cond);
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure Relation_Matched()
    var
        R: Record "PCA Row";
    begin
        R.Kind := R.Kind::A;
        Error('matched %1', R.Relation(R.Cond));
    end;

    [Test]
    procedure Relation_CaptionedField_Unmatched()
    var
        R: Record "PCA Row";
        N: Integer;
    begin
        R.Kind := R.Kind::B;
        asserterror N := R.Relation(R.CondCap);
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure Relation_CaptionedTable_Unmatched()
    var
        R: Record "PCA Captioned";
        N: Integer;
    begin
        R.Kind := R.Kind::B;
        asserterror N := R.Relation(R.Cond);
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure Relation_SystemField()
    var
        R: Record "PCA Row";
        N: Integer;
    begin
        asserterror N := R.Relation(R.SystemId);
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;
}

codeunit 50966 "PCA Company Tests"
{
    Subtype = Test;

    local procedure OtherCompany(): Text
    var
        Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        if not Company.FindFirst() then
            Error('no other company');
        exit(Company.Name);
    end;

    local procedure Seed(OtherName: Text)
    var
        Src: Record "PCA Row";
        Other: Record "PCA Row";
    begin
        Src.DeleteAll();
        Src.Id := 'SRC';
        Src.Insert();
        Other.ChangeCompany(OtherName);
        Other.DeleteAll();
        Other.Init();
        Other.Id := 'SRC';
        Other.Note := 'there';
        Other.Insert();
    end;

    [Test]
    procedure CopyModify_OtherCompany()
    var
        Src: Record "PCA Row";
        C: Record "PCA Row";
        OtherName: Text;
    begin
        OtherName := OtherCompany();
        Seed(OtherName);
        Src.Get('SRC');
        C := Src;
        C.ChangeCompany(OtherName);
        C.Note := 'modified';
        asserterror C.Modify();
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure CopyModifyTrue_OtherCompany()
    var
        Src: Record "PCA Row";
        C: Record "PCA Row";
        OtherName: Text;
    begin
        OtherName := OtherCompany();
        Seed(OtherName);
        Src.Get('SRC');
        C := Src;
        C.ChangeCompany(OtherName);
        C.Note := 'modified';
        asserterror C.Modify(true);
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure OwnModify_OtherCompany()
    var
        Src: Record "PCA Row";
        OtherName: Text;
    begin
        OtherName := OtherCompany();
        Seed(OtherName);
        Src.Get('SRC');
        Src.ChangeCompany(OtherName);
        Src.Note := 'modified';
        asserterror Src.Modify();
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure RecordRefModify_OtherCompany()
    var
        Src: Record "PCA Row";
        R: RecordRef;
        OtherName: Text;
    begin
        OtherName := OtherCompany();
        Seed(OtherName);
        Src.Get('SRC');
        R.GetTable(Src);
        R.ChangeCompany(OtherName);
        R.Field(5).Value := 'modified';
        asserterror R.Modify();
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure CopyDelete_OtherCompany()
    var
        Src: Record "PCA Row";
        C: Record "PCA Row";
        OtherName: Text;
    begin
        OtherName := OtherCompany();
        Seed(OtherName);
        Src.Get('SRC');
        C := Src;
        C.ChangeCompany(OtherName);
        asserterror C.Delete();
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure CopyModifyBoolean_OtherCompany()
    var
        Src: Record "PCA Row";
        C: Record "PCA Row";
        OtherName: Text;
        Done: Boolean;
    begin
        OtherName := OtherCompany();
        Seed(OtherName);
        Src.Get('SRC');
        C := Src;
        C.ChangeCompany(OtherName);
        C.Note := 'modified';
        asserterror Done := C.Modify();
        Error('%1 | %2 | %3', GetLastErrorText(), GetLastErrorCode(), Done);
    end;

    [Test]
    procedure CopyModify_TableWithOnModify()
    var
        Src: Record "PCA Trigger Row";
        Other: Record "PCA Trigger Row";
        C: Record "PCA Trigger Row";
        OtherName: Text;
    begin
        OtherName := OtherCompany();
        Src.DeleteAll();
        Src.Id := 'SRC';
        Src.Insert();
        Other.ChangeCompany(OtherName);
        Other.DeleteAll();
        Other.Id := 'SRC';
        Other.Insert();
        Src.Get('SRC');
        C := Src;
        C.ChangeCompany(OtherName);
        C.Note := 'modified';
        asserterror C.Modify();
        Error('%1 | %2', GetLastErrorText(), GetLastErrorCode());
    end;
}
