// Temporary records: Insert, Modify and Rename onto a duplicate of a disabled and of an enabled unique key, result used and not, Record and RecordRef.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-rename-method
// Scope: in-scope
// Fixtures used: Assert; own tables
table 73710 "LT DKS Tmp Dis"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Code[10]) { }
        field(3; Y; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(KY; Y) { Unique = true; Enabled = false; }
    }
}

table 73711 "LT DKS Tmp Ena"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; X; Code[10]) { }
        field(3; Y; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(KY; Y) { Unique = true; }
    }
}

codeunit 73710 "LT DKS Temporary Writes"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure TempDis_Rename_Used_Record()
    begin
        L := '';
        RunDisRec('Rename', true);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Rename_Used_Record');
    end;

    [Test]
    procedure TempDis_Rename_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'Rename', true);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Rename_Used_RecordRef');
    end;

    [Test]
    procedure TempDis_Rename_Stmt_Record()
    begin
        L := '';
        RunDisRec('Rename', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Rename_Stmt_Record');
    end;

    [Test]
    procedure TempDis_Rename_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'Rename', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Rename_Stmt_RecordRef');
    end;

    [Test]
    procedure TempDis_RenameToPK_Used_Record()
    begin
        L := '';
        RunDisRec('RenameToPK', true);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Dis already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempDis_RenameToPK_Used_Record');
    end;

    [Test]
    procedure TempDis_RenameToPK_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'RenameToPK', true);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Dis already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempDis_RenameToPK_Used_RecordRef');
    end;

    [Test]
    procedure TempDis_RenameToPK_Stmt_Record()
    begin
        L := '';
        RunDisRec('RenameToPK', false);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Dis already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempDis_RenameToPK_Stmt_Record');
    end;

    [Test]
    procedure TempDis_RenameToPK_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'RenameToPK', false);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Dis already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempDis_RenameToPK_Stmt_RecordRef');
    end;

    [Test]
    procedure TempDis_Insert_Used_Record()
    begin
        L := '';
        RunDisRec('Insert', true);
        Assert.AreEqual('returned No; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Insert_Used_Record');
    end;

    [Test]
    procedure TempDis_Insert_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'Insert', true);
        Assert.AreEqual('returned No; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Insert_Used_RecordRef');
    end;

    [Test]
    procedure TempDis_Insert_Stmt_Record()
    begin
        L := '';
        RunDisRec('Insert', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Insert_Stmt_Record');
    end;

    [Test]
    procedure TempDis_Insert_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'Insert', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Insert_Stmt_RecordRef');
    end;

    [Test]
    procedure TempDis_Modify_Used_Record()
    begin
        L := '';
        RunDisRec('Modify', true);
        Assert.AreEqual('returned No; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Modify_Used_Record');
    end;

    [Test]
    procedure TempDis_Modify_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'Modify', true);
        Assert.AreEqual('returned No; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Modify_Used_RecordRef');
    end;

    [Test]
    procedure TempDis_Modify_Stmt_Record()
    begin
        L := '';
        RunDisRec('Modify', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Modify_Stmt_Record');
    end;

    [Test]
    procedure TempDis_Modify_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Dis", 'Modify', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Dis that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempDis_Modify_Stmt_RecordRef');
    end;

    [Test]
    procedure TempEna_Rename_Used_Record()
    begin
        L := '';
        RunEnaRec('Rename', true);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Rename_Used_Record');
    end;

    [Test]
    procedure TempEna_Rename_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'Rename', true);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Rename_Used_RecordRef');
    end;

    [Test]
    procedure TempEna_Rename_Stmt_Record()
    begin
        L := '';
        RunEnaRec('Rename', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Rename_Stmt_Record');
    end;

    [Test]
    procedure TempEna_Rename_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'Rename', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Rename_Stmt_RecordRef');
    end;

    [Test]
    procedure TempEna_RenameToPK_Used_Record()
    begin
        L := '';
        RunEnaRec('RenameToPK', true);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Ena already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempEna_RenameToPK_Used_Record');
    end;

    [Test]
    procedure TempEna_RenameToPK_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'RenameToPK', true);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Ena already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempEna_RenameToPK_Used_RecordRef');
    end;

    [Test]
    procedure TempEna_RenameToPK_Stmt_Record()
    begin
        L := '';
        RunEnaRec('RenameToPK', false);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Ena already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempEna_RenameToPK_Stmt_Record');
    end;

    [Test]
    procedure TempEna_RenameToPK_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'RenameToPK', false);
        Assert.AreEqual('raised DB:RecordExists: The record in table LT DKS Tmp Ena already exists. Identification fields and values: Id=''1''; current 2,B,2; rows (1,A,1) (2,B,2)', L, 'TempEna_RenameToPK_Stmt_RecordRef');
    end;

    [Test]
    procedure TempEna_Insert_Used_Record()
    begin
        L := '';
        RunEnaRec('Insert', true);
        Assert.AreEqual('returned No; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Insert_Used_Record');
    end;

    [Test]
    procedure TempEna_Insert_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'Insert', true);
        Assert.AreEqual('returned No; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Insert_Used_RecordRef');
    end;

    [Test]
    procedure TempEna_Insert_Stmt_Record()
    begin
        L := '';
        RunEnaRec('Insert', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Insert_Stmt_Record');
    end;

    [Test]
    procedure TempEna_Insert_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'Insert', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 3,C,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Insert_Stmt_RecordRef');
    end;

    [Test]
    procedure TempEna_Modify_Used_Record()
    begin
        L := '';
        RunEnaRec('Modify', true);
        Assert.AreEqual('returned No; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Modify_Used_Record');
    end;

    [Test]
    procedure TempEna_Modify_Used_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'Modify', true);
        Assert.AreEqual('returned No; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Modify_Used_RecordRef');
    end;

    [Test]
    procedure TempEna_Modify_Stmt_Record()
    begin
        L := '';
        RunEnaRec('Modify', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Modify_Stmt_Record');
    end;

    [Test]
    procedure TempEna_Modify_Stmt_RecordRef()
    begin
        L := '';
        RunRef(Database::"LT DKS Tmp Ena", 'Modify', false);
        Assert.AreEqual('raised DB:RecordExists: There is already a record in table LT DKS Tmp Ena that has the same values in a unique index for the following fields: Y=''1''; current 2,B,1; rows (1,A,1) (2,B,2)', L, 'TempEna_Modify_Stmt_RecordRef');
    end;

    local procedure RunDisRec(Op: Text; Used: Boolean)
    var
        Tmp: Record "LT DKS Tmp Dis" temporary;
        Res: Text;
    begin
        Tmp.Id := 1; Tmp.X := 'A'; Tmp.Y := 1; Tmp.Insert();
        Tmp.Id := 2; Tmp.X := 'B'; Tmp.Y := 2; Tmp.Insert();
        ClearLastError();
        if not DoDis(Tmp, Op, Used, Res) then
            Res := 'raised ' + GetLastErrorCode() + ': ' + GetLastErrorText();
        L := Res + '; current ' + Format(Tmp.Id) + ',' + Tmp.X + ',' + Format(Tmp.Y) + '; rows';
        Tmp.Reset();
        if Tmp.FindSet() then
            repeat
                L += ' (' + Format(Tmp.Id) + ',' + Tmp.X + ',' + Format(Tmp.Y) + ')';
            until Tmp.Next() = 0;
    end;

    [TryFunction]
    local procedure DoDis(var Tmp: Record "LT DKS Tmp Dis" temporary; Op: Text; Used: Boolean; var Res: Text)
    begin
        case Op of
            'Rename':
                begin
                    Tmp.Y := 1;
                    if Used then Res := 'returned ' + Format(Tmp.Rename(9)) else begin Tmp.Rename(9); Res := 'done'; end;
                end;
            'RenameToPK':
                if Used then Res := 'returned ' + Format(Tmp.Rename(1)) else begin Tmp.Rename(1); Res := 'done'; end;
            'Insert':
                begin
                    Tmp.Id := 3; Tmp.X := 'C'; Tmp.Y := 1;
                    if Used then Res := 'returned ' + Format(Tmp.Insert()) else begin Tmp.Insert(); Res := 'done'; end;
                end;
            'Modify':
                begin
                    Tmp.Y := 1;
                    if Used then Res := 'returned ' + Format(Tmp.Modify()) else begin Tmp.Modify(); Res := 'done'; end;
                end;
        end;
    end;

    local procedure RunEnaRec(Op: Text; Used: Boolean)
    var
        Tmp: Record "LT DKS Tmp Ena" temporary;
        Res: Text;
    begin
        Tmp.Id := 1; Tmp.X := 'A'; Tmp.Y := 1; Tmp.Insert();
        Tmp.Id := 2; Tmp.X := 'B'; Tmp.Y := 2; Tmp.Insert();
        ClearLastError();
        if not DoEna(Tmp, Op, Used, Res) then
            Res := 'raised ' + GetLastErrorCode() + ': ' + GetLastErrorText();
        L := Res + '; current ' + Format(Tmp.Id) + ',' + Tmp.X + ',' + Format(Tmp.Y) + '; rows';
        Tmp.Reset();
        if Tmp.FindSet() then
            repeat
                L += ' (' + Format(Tmp.Id) + ',' + Tmp.X + ',' + Format(Tmp.Y) + ')';
            until Tmp.Next() = 0;
    end;

    [TryFunction]
    local procedure DoEna(var Tmp: Record "LT DKS Tmp Ena" temporary; Op: Text; Used: Boolean; var Res: Text)
    begin
        case Op of
            'Rename':
                begin
                    Tmp.Y := 1;
                    if Used then Res := 'returned ' + Format(Tmp.Rename(9)) else begin Tmp.Rename(9); Res := 'done'; end;
                end;
            'RenameToPK':
                if Used then Res := 'returned ' + Format(Tmp.Rename(1)) else begin Tmp.Rename(1); Res := 'done'; end;
            'Insert':
                begin
                    Tmp.Id := 3; Tmp.X := 'C'; Tmp.Y := 1;
                    if Used then Res := 'returned ' + Format(Tmp.Insert()) else begin Tmp.Insert(); Res := 'done'; end;
                end;
            'Modify':
                begin
                    Tmp.Y := 1;
                    if Used then Res := 'returned ' + Format(Tmp.Modify()) else begin Tmp.Modify(); Res := 'done'; end;
                end;
        end;
    end;

    local procedure RunRef(TableNo: Integer; Op: Text; Used: Boolean)
    var
        Ref: RecordRef;
        Res: Text;
    begin
        Ref.Open(TableNo, true);
        SetRef(Ref, 1, 'A', 1); Ref.Insert();
        SetRef(Ref, 2, 'B', 2); Ref.Insert();
        ClearLastError();
        if not DoRef(Ref, Op, Used, Res) then
            Res := 'raised ' + GetLastErrorCode() + ': ' + GetLastErrorText();
        L := Res + '; current ' + RefRow(Ref) + '; rows';
        Ref.Reset();
        if Ref.FindSet() then
            repeat
                L += ' (' + RefRow(Ref) + ')';
            until Ref.Next() = 0;
    end;

    local procedure SetRef(var Ref: RecordRef; Id: Integer; X: Code[10]; Y: Integer)
    begin
        Ref.Field(1).Value := Id;
        Ref.Field(2).Value := X;
        Ref.Field(3).Value := Y;
    end;

    local procedure RefRow(var Ref: RecordRef): Text
    begin
        exit(Format(Ref.Field(1).Value) + ',' + Format(Ref.Field(2).Value) + ',' + Format(Ref.Field(3).Value));
    end;

    [TryFunction]
    local procedure DoRef(var Ref: RecordRef; Op: Text; Used: Boolean; var Res: Text)
    begin
        case Op of
            'Rename':
                begin
                    Ref.Field(3).Value := 1;
                    if Used then Res := 'returned ' + Format(Ref.Rename(9)) else begin Ref.Rename(9); Res := 'done'; end;
                end;
            'RenameToPK':
                if Used then Res := 'returned ' + Format(Ref.Rename(1)) else begin Ref.Rename(1); Res := 'done'; end;
            'Insert':
                begin
                    SetRef(Ref, 3, 'C', 1);
                    if Used then Res := 'returned ' + Format(Ref.Insert()) else begin Ref.Insert(); Res := 'done'; end;
                end;
            'Modify':
                begin
                    Ref.Field(3).Value := 1;
                    if Used then Res := 'returned ' + Format(Ref.Modify()) else begin Ref.Modify(); Res := 'done'; end;
                end;
        end;
    end;
}
