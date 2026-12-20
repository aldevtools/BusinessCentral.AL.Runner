
table 64200 "BGR Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 64204 "BGR Row 2"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 64205 "BGR Media"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 64206 "BGR Auto"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 64209 "BGR Trunc"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 64208 "BGR Blob"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 64207 "BGR Media Base"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; N; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 64201 "BGR Worker"
{
    TableNo = "BGR Row";

    trigger OnRun()
    begin
        case Rec."Key" of
            'M01':
                W_M01();
            'M02':
                W_M02();
            'D01':
                W_D01();
            'D02':
                W_D02();
            'X01':
                W_X01();
            'X02':
                W_X02();
            'X03':
                W_X03();
            'X04':
                W_X04();
            'X05':
                W_X05();
            'X06':
                W_X06();
            'X07':
                W_X07();
            'X08':
                W_X08();
            'X09':
                W_X09();
            'C01':
                W_C01();
            'C02':
                W_C02();
            'C03':
                W_C03();
            'C04':
                W_C04();
            'C05':
                W_C05();
            'C06':
                W_C06();
            'C07':
                W_C07();
            'C08':
                W_C08();
            'C09':
                W_C09();
            'C11':
                W_C11();
            'C12':
                W_C12();
            'C13':
                W_C13();
            'C14':
                W_C14();
            'C15':
                W_C15();
            'T01':
                W_T01();
            'T02':
                W_T02();
            'T03':
                W_T03();
            'T04':
                W_T04();
            'T05':
                W_T05();
            'N01':
                W_N01();
            'N02':
                W_N02();
            'N03':
                W_N03();
            'N04':
                W_N04();
            'N05':
                W_N05();
            'N06':
                W_N06();
            'N07':
                W_N07();
            'N08':
                W_N08();
            'N09':
                W_N09();
            'N10':
                W_N10();
            'N11':
                W_N11();
            'N12':
                W_N12();
            'N13':
                W_N13();
            'E01':
                W_E01();
            'E02':
                W_E02();
            'E03':
                W_E03();
            'E04':
                W_E04();
            'O01':
                W_O01();
            'O02':
                W_O02();
            'O03':
                W_O03();
            'O04':
                W_O04();
            'O05':
                W_O05();
            'O06':
                W_O06();
            'O07':
                W_O07();
            'O08':
                W_O08();
            'O09':
                W_O09();
            'O10':
                W_O10();
            'P01':
                W_P01();
            'P02':
                W_P02();
            'P03':
                W_P03();
            'P04':
                W_P04();
            'L01':
                W_L01();
            'L02':
                W_L02();
            'L03':
                W_L03();
            'L04':
                W_L04();
            'L05':
                W_L05();
            'L06':
                W_L06();
            'L07':
                W_L07();
            'L08':
                W_L08();
            'L09':
                W_L09();
            'L10':
                W_L10();
            'K01':
                W_K01();
            'K02':
                W_K02();
            'K03':
                W_K03();
            'K04':
                W_K04();
            'K05':
                W_K05();
            'Q01':
                W_Q01();
            'Q02':
                W_Q02();
            'I01':
                W_I01();
            'I02':
                W_I02();
            'I03':
                W_I03();
            'I04':
                W_I04();
            'I05':
                W_I05();
            'I06':
                W_I06();
            'A01':
                W_A01();
            'A02':
                W_A02();
            'M01c':
                W_M01c();
            'D01c':
                W_D01c();
            'O01c':
                W_O01c();
            'O02c':
                W_O02c();
            'O03c':
                W_O03c();
            'O05c':
                W_O05c();
            'O06c':
                W_O06c();
            'O07c':
                W_O07c();
            'O08c':
                W_O08c();
            'P01c':
                W_P01c();
            'P04c':
                W_P04c();
            'L05c':
                W_L05c();
            'L06c':
                W_L06c();
            'L09c':
                W_L09c();
            'K05c':
                W_K05c();
            'I05c':
                W_I05c();
            else
                Error('unknown scenario %1', Rec."Key");
        end;
    end;

    local procedure W_M01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('M01-A', 'SESSION');
        SetV('M01-B', 'SESSION');
        Error('bgr session fails on purpose');
    end;

    local procedure W_M02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('M02-1', 'SESSION');
        SetV('M02-2', 'SESSION');
        SetV('M02-3', 'SESSION');
        SetV('M02-4', 'SESSION');
        SetV('M02-5', 'SESSION');
        Error('bgr session fails on purpose');
    end;

    local procedure W_D01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Del('D01-A');
        Del('D01-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_D02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Del('D02-1');
        Del('D02-2');
        Del('D02-3');
        Del('D02-4');
        Del('D02-5');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('X01-A');
        SetV('X01-B', 'SESSION');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('X02-A');
        Del('X02-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('X03-A', 'SESSION');
        Del('X03-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('X04-A');
        SetV('X04-B', 'SESSION');
        Del('X04-C');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('X05-A');
        SetV('X05-A', 'MODIFIED');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X06()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('X06-A');
        Del('X06-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X07()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Del('X07-A');
        Put('X07-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X08()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('X08-A', 'V1');
        SetV('X08-A', 'V2');
        Error('bgr session fails on purpose');
    end;

    local procedure W_X09()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('X09-A', 'SESSION');
        Del('X09-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Commit();
        SetV('C01-A', 'SESSION');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Commit();
        Del('C02-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('C03-A', 'SESSION');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_C04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Del('C04-A');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_C05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('C05-A', 'SESSION');
        Commit();
        SetV('C05-B', 'SESSION');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C06()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Del('C06-A');
        Commit();
        Del('C06-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C07()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('C07-A', 'SESSION');
        Commit();
        Del('C07-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C08()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Del('C08-A');
        Commit();
        SetV('C08-B', 'SESSION');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C09()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('C09-A');
        Commit();
        Del('C09-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C11()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('C11-A');
        Commit();
        Put('C11-B');
        Commit();
        Put('C11-C');
        Commit();
        Put('C11-D');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C12()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('C12-1');
        Commit();
        Put('C12-2');
        Commit();
        Put('C12-3');
        Commit();
        Put('C12-4');
        Commit();
        Put('C12-5');
        Commit();
        Put('C12-6');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C13()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Commit();
        Commit();
        Commit();
        Put('C13-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C14()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('C14-A', 'SESSION');
        Commit();
        Del('C14-B');
        Commit();
        Put('C14-C');
        Commit();
        SetV('C14-D', 'SESSION');
        Del('C14-E');
        Put('C14-F');
        Error('bgr session fails on purpose');
    end;

    local procedure W_C15()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        for i := 1 to 10 do begin
            Put('C15-' + Format(i));
            Commit()
        end;
        Put('C15-X');
        Error('bgr session fails on purpose');
    end;

    local procedure W_T01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('T01-A');
        Put2('T01-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_T02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('T02-A');
        Commit();
        Put2('T02-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_T03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put2('T03-B');
        Commit();
        Put('T03-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_T04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('T04-A', 'SESSION');
        Del2('T04-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_T05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('T05-A');
        Commit();
        Put2('T05-B');
        Commit();
        SetV('T05-C', 'SESSION');
        Del2('T05-D');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N01-A');
        Nest('N01', 'COMMIT');
        Put('N01-C');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N02-A');
        Nest('N02', 'PLAIN');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N03-A');
        Nest('N03', 'FAIL');
        Put('N03-C');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N04-A');
        Commit();
        Nest('N04', 'PLAIN');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N05-A');
        Nest('N05', 'COMMITFAIL');
        Put('N05-C');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N06()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Nest('N06', 'COMMIT');
        Put('N06-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N07()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Nest('N07', 'PLAIN');
        Put('N07-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N08()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Nest('N08', 'FAIL');
        Put('N08-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N09()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Nest('N09', 'COMMITFAIL');
        Put('N09-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N10()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N10-A');
        NestRun('N10', 'COMMIT');
        Put('N10-C');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N11()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N11-A');
        NestRun('N11', 'PLAIN');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N12()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('N12-A');
        Commit();
        Nest('N12', 'PLAIN');
        Nest('N12X', 'PLAIN');
        Error('bgr session fails on purpose');
    end;

    local procedure W_N13()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Nest('N13', 'PLAIN');
        Nest('N13X', 'COMMIT');
        Put('N13-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_E01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('E01-A');
        Row.Get('E01-MISSING');
        Error('bgr session fails on purpose');
    end;

    local procedure W_E02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('E02-A');
        i := 0;
        i := 5 div i;
        Error('bgr session fails on purpose');
    end;

    local procedure W_E03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        Msg: Text;
    begin
        Put('E03-A');
        Msg := 'bgr text variable error';
        Error(Msg);
        Error('bgr session fails on purpose');
    end;

    local procedure W_E04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('E04-A');
        Error('bgr %1 error', 'substituted');
        Error('bgr session fails on purpose');
    end;

    local procedure W_O01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.SetFilter("Key", 'O01-*');
        Row.DeleteAll();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.SetFilter("Key", 'O02-*');
        Row.ModifyAll(Value, 'SESSION');
        Error('bgr session fails on purpose');
    end;

    local procedure W_O03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.Get('O03-A');
        Row.Rename('O03-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_O04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O04-A';
        RecRef.Field(2).Value := 'SESSION';
        RecRef.Insert();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O05-A';
        RecRef.Find('=');
        RecRef.Field(2).Value := 'SESSION';
        RecRef.Modify();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O06()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O06-A';
        RecRef.Find('=');
        RecRef.Delete();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O07()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).SetFilter('O07-*');
        RecRef.DeleteAll();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O08()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O08-A';
        RecRef.Find('=');
        RecRef.Rename('O08-B');
        Error('bgr session fails on purpose');
    end;

    local procedure W_O09()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('O09-A');
        Commit();
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O09-B';
        RecRef.Field(2).Value := 'SESSION';
        RecRef.Insert();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O10()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('O10-A');
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O10-B';
        RecRef.Field(2).Value := 'SESSION';
        RecRef.Insert();
        Error('bgr session fails on purpose');
    end;

    local procedure W_P01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        Tr: Record "BGR Trunc";
    begin
        Tr.Truncate();
        Error('bgr session fails on purpose');
    end;

    local procedure W_P02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        Tr: Record "BGR Trunc";
    begin
        Put('P02-A');
        Tr.Truncate();
        Error('bgr session fails on purpose');
    end;

    local procedure W_P03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        Tr: Record "BGR Trunc";
    begin
        Put('P03-A');
        Commit();
        Tr.Truncate();
        Error('bgr session fails on purpose');
    end;

    local procedure W_P04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Trunc");
        RecRef.Truncate();
        Error('bgr session fails on purpose');
    end;

    local procedure W_L01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('L01-A');
        Row.Get('L01-A');
        Row.AddLink('https://l01.example/', 'x');
        Error('bgr session fails on purpose');
    end;

    local procedure W_L02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.Get('L02-B');
        Row.AddLink('https://l02.example/', 'x');
        Error('bgr session fails on purpose');
    end;

    local procedure W_L03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('L03-A');
        Commit();
        Row.Get('L03-B');
        Row.AddLink('https://l03.example/', 'x');
        Error('bgr session fails on purpose');
    end;

    local procedure W_L04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.Get('L04-B');
        Row.AddLink('https://l04.example/', 'x');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_L05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('L05-A');
        Row.Get('L05-B');
        Row.DeleteLinks();
        Error('bgr session fails on purpose');
    end;

    local procedure W_L06()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        RecLink: Record "Record Link";
    begin
        Row.Get('L06-B');
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.FindFirst();
        Row.DeleteLink(RecLink."Link ID");
        Error('bgr session fails on purpose');
    end;

    local procedure W_L07()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.Get('L07-C');
        Row2.Get('L07-B');
        Row.CopyLinks(Row2);
        Error('bgr session fails on purpose');
    end;

    local procedure W_L08()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'L08-B';
        RecRef.Find('=');
        RecRef.AddLink('https://l08.example/', 'x');
        Error('bgr session fails on purpose');
    end;

    local procedure W_L09()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'L09-B';
        RecRef.Find('=');
        RecRef.DeleteLinks();
        Error('bgr session fails on purpose');
    end;

    local procedure W_L10()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        RecRef2: RecordRef;
    begin
        Row.Get('L10-B');
        RecRef.GetTable(Row);
        Row.Get('L10-C');
        RecRef2.GetTable(Row);
        RecRef2.CopyLinks(RecRef);
        Error('bgr session fails on purpose');
    end;

    local procedure W_K01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('K01-A');
        NewTask();
        Error('bgr session fails on purpose');
    end;

    local procedure W_K02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        NewTask();
        Error('bgr session fails on purpose');
    end;

    local procedure W_K03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('K03-A');
        Commit();
        NewTask();
        Error('bgr session fails on purpose');
    end;

    local procedure W_K04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        NewTask();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_K05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        CancelTasks();
        Error('bgr session fails on purpose');
    end;

    local procedure W_Q01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        PutMedia('Q01-A', true);
        Error('bgr session fails on purpose');
    end;

    local procedure W_Q02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        PutMedia('Q02-A', false);
        Commit();
        ImportMedia('Q02-A');
        Error('bgr session fails on purpose');
    end;

    local procedure W_I01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('I01-A');
        IsolatedStorage.Set('BGR-I01', 'v', DataScope::Module);
        Error('bgr session fails on purpose');
    end;

    local procedure W_I02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        IsolatedStorage.Set('BGR-I02', 'v', DataScope::Module);
        Error('bgr session fails on purpose');
    end;

    local procedure W_I03()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('I03-A');
        Commit();
        IsolatedStorage.Set('BGR-I03', 'v', DataScope::Module);
        Error('bgr session fails on purpose');
    end;

    local procedure W_I04()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        IsolatedStorage.Set('BGR-I04', 'v', DataScope::Module);
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_I05()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        IsolatedStorage.Delete('BGR-I05', DataScope::Module);
        Error('bgr session fails on purpose');
    end;

    local procedure W_I06()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        IsolatedStorage.Set('BGR-I06C', 'v', DataScope::Company);
        IsolatedStorage.Set('BGR-I06U', 'v', DataScope::User);
        Error('bgr session fails on purpose');
    end;

    local procedure W_A01()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        PutAuto();
        PutAuto();
        Error('bgr session fails on purpose');
    end;

    local procedure W_A02()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        PutAuto();
        Commit();
        PutAuto();
        Error('bgr session fails on purpose');
    end;

    local procedure W_M01c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        SetV('M01c-A', 'SESSION');
        SetV('M01c-B', 'SESSION');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_D01c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Del('D01c-A');
        Del('D01c-B');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O01c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.SetFilter("Key", 'O01c-*');
        Row.DeleteAll();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O02c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.SetFilter("Key", 'O02c-*');
        Row.ModifyAll(Value, 'SESSION');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O03c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Row.Get('O03c-A');
        Row.Rename('O03c-B');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O05c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O05c-A';
        RecRef.Find('=');
        RecRef.Field(2).Value := 'SESSION';
        RecRef.Modify();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O06c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O06c-A';
        RecRef.Find('=');
        RecRef.Delete();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O07c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).SetFilter('O07c-*');
        RecRef.DeleteAll();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_O08c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'O08c-A';
        RecRef.Find('=');
        RecRef.Rename('O08c-B');
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_P01c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        Tr: Record "BGR Trunc";
    begin
        Tr.Truncate();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_P04c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Trunc");
        RecRef.Truncate();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_L05c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        Put('L05c-A');
        Row.Get('L05c-B');
        Row.DeleteLinks();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_L06c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
        RecLink: Record "Record Link";
    begin
        Row.Get('L06c-B');
        RecLink.SetRange("Record ID", Row.RecordId());
        RecLink.FindFirst();
        Row.DeleteLink(RecLink."Link ID");
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_L09c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        RecRef.Open(Database::"BGR Row");
        RecRef.Field(1).Value := 'L09c-B';
        RecRef.Find('=');
        RecRef.DeleteLinks();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_K05c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        CancelTasks();
        Commit();
        Error('bgr session fails on purpose');
    end;

    local procedure W_I05c()
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row";
        RecRef: RecordRef;
        i: Integer;
        b: BigInteger;
    begin
        IsolatedStorage.Delete('BGR-I05', DataScope::Module);
        Commit();
        Error('bgr session fails on purpose');
    end;


    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;

    local procedure Put2(RowKey: Code[30])
    var
        Row: Record "BGR Row 2";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;

    local procedure SetV(RowKey: Code[30]; NewValue: Text[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(RowKey);
        Row.Value := NewValue;
        Row.Modify();
    end;

    local procedure Del(RowKey: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(RowKey);
        Row.Delete();
    end;

    local procedure Del2(RowKey: Code[30])
    var
        Row: Record "BGR Row 2";
    begin
        Row.Get(RowKey);
        Row.Delete();
    end;

    // Codeunit.Run of "BGR Nested" with the scenario as its key; the result is ignored.
    local procedure Nest(Scenario: Code[30]; Mode: Text[30])
    var
        Row: Record "BGR Row";
    begin
        Row."Key" := Scenario;
        Row.Value := Mode;
        if Codeunit.Run(Codeunit::"BGR Nested", Row) then;
    end;

    local procedure NestRun(Scenario: Code[30]; Mode: Text[30])
    var
        Row: Record "BGR Row";
    begin
        Row."Key" := Scenario;
        Row.Value := Mode;
        Codeunit.Run(Codeunit::"BGR Nested", Row);
    end;

    local procedure NewTask()
    begin
        TaskScheduler.CreateTask(Codeunit::"BGR Noop", 0, true, CompanyName(), CreateDateTime(CalcDate('<+30D>', Today()), 120000T));
    end;

    local procedure CancelTasks()
    var
        Task: Record "Scheduled Task";
    begin
        Task.SetRange("Run Codeunit", Codeunit::"BGR Noop");
        if Task.FindSet() then
            repeat
                TaskScheduler.CancelTask(Task.ID);
            until Task.Next() = 0;
    end;

    local procedure PutMedia(RowKey: Code[30]; WithMedia: Boolean)
    var
        Row: Record "BGR Media";
    begin
        Row."Key" := RowKey;
        if WithMedia then
            Pic(Row);
        Row.Insert();
    end;

    local procedure ImportMedia(RowKey: Code[30])
    var
        Row: Record "BGR Media";
    begin
        Row.Get(RowKey);
        Pic(Row);
        Row.Modify();
    end;

    local procedure Pic(var Row: Record "BGR Media")
    var
        Tmp: Record "BGR Blob" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Tmp.Data.CreateOutStream(OutS);
        OutS.WriteText('GIF89a not really a picture');
        Tmp.Insert();
        Tmp.CalcFields(Data);
        Tmp.Data.CreateInStream(InS);
        Row.Pic.ImportStream(InS, 'bgr.png', 'image/png');
    end;

    local procedure PutAuto()
    var
        Auto: Record "BGR Auto";
    begin
        Auto.Note := 'SESSION';
        Auto.Insert();
    end;

}

codeunit 64202 "BGR Nested"
{
    TableNo = "BGR Row";

    trigger OnRun()
    begin
        case Rec.Value of
            'COMMIT':
                begin
                    Put(Rec."Key" + '-B');
                    Commit();
                end;
            'PLAIN':
                Put(Rec."Key" + '-B');
            'FAIL':
                begin
                    Put(Rec."Key" + '-B');
                    Error('bgr nested fails');
                end;
            'COMMITFAIL':
                begin
                    Commit();
                    Put(Rec."Key" + '-B');
                    Error('bgr nested fails after a Commit');
                end;
        end;
    end;

    local procedure Put(RowKey: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row."Key" := RowKey;
        Row.Value := 'SESSION';
        Row.Insert();
    end;
}

codeunit 64203 "BGR Noop"
{
    trigger OnRun()
    begin
    end;
}

codeunit 64210 "BGR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        HarnessRefused: Boolean;

    [Test]
    procedure Session_StartSession_ModifyTwoRowsThenError_ASTARTERBSTARTER()
    // CLAIM: (Cell M01) In the session: modify two rows, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('M01-');
        Seed('M01-A');
        Seed('M01-B');
        if StartAndWait('M01', Observer) then begin
            Observer.Observe('A', Format(V('M01-A')));
            Observer.Observe('B', Format(V('M01-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyFiveRowsThenError_1STARTER2STARTER3STARTER4STARTER5STARTER()
    // CLAIM: (Cell M02) In the session: modify five rows, then Error; on BC 28.5 and 29.0 the starter then reads: 1 = STARTER, 2 = STARTER, 3 = STARTER, 4 = STARTER, 5 = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('M02-');
        Seed('M02-1');
        Seed('M02-2');
        Seed('M02-3');
        Seed('M02-4');
        Seed('M02-5');
        if StartAndWait('M02', Observer) then begin
            Observer.Observe('1', Format(V('M02-1')));
            Observer.Observe('2', Format(V('M02-2')));
            Observer.Observe('3', Format(V('M02-3')));
            Observer.Observe('4', Format(V('M02-4')));
            Observer.Observe('5', Format(V('M02-5')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('1', 'STARTER');
        Observer.Expect('2', 'STARTER');
        Observer.Expect('3', 'STARTER');
        Observer.Expect('4', 'STARTER');
        Observer.Expect('5', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteTwoRowsThenError_ASTARTERBSTARTER()
    // CLAIM: (Cell D01) In the session: delete two rows, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('D01-');
        Seed('D01-A');
        Seed('D01-B');
        if StartAndWait('D01', Observer) then begin
            Observer.Observe('A', Format(V('D01-A')));
            Observer.Observe('B', Format(V('D01-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteFiveRowsThenError_1STARTER2STARTER3STARTER4STARTER5STARTER()
    // CLAIM: (Cell D02) In the session: delete five rows, then Error; on BC 28.5 and 29.0 the starter then reads: 1 = STARTER, 2 = STARTER, 3 = STARTER, 4 = STARTER, 5 = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('D02-');
        Seed('D02-1');
        Seed('D02-2');
        Seed('D02-3');
        Seed('D02-4');
        Seed('D02-5');
        if StartAndWait('D02', Observer) then begin
            Observer.Observe('1', Format(V('D02-1')));
            Observer.Observe('2', Format(V('D02-2')));
            Observer.Observe('3', Format(V('D02-3')));
            Observer.Observe('4', Format(V('D02-4')));
            Observer.Observe('5', Format(V('D02-5')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('1', 'STARTER');
        Observer.Expect('2', 'STARTER');
        Observer.Expect('3', 'STARTER');
        Observer.Expect('4', 'STARTER');
        Observer.Expect('5', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertAndModifyThenError_ANoRowBSTARTER()
    // CLAIM: (Cell X01) In the session: insert and modify, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X01-');
        Seed('X01-B');
        if StartAndWait('X01', Observer) then begin
            Observer.Observe('A', Format(V('X01-A')));
            Observer.Observe('B', Format(V('X01-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertAndDeleteThenError_ANoRowBSTARTER()
    // CLAIM: (Cell X02) In the session: insert and delete, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X02-');
        Seed('X02-B');
        if StartAndWait('X02', Observer) then begin
            Observer.Observe('A', Format(V('X02-A')));
            Observer.Observe('B', Format(V('X02-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyAndDeleteThenError_ASTARTERBSTARTER()
    // CLAIM: (Cell X03) In the session: modify and delete, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X03-');
        Seed('X03-A');
        Seed('X03-B');
        if StartAndWait('X03', Observer) then begin
            Observer.Observe('A', Format(V('X03-A')));
            Observer.Observe('B', Format(V('X03-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertModifyAndDeleteThenError_ANoRowBSTARTERCSTARTER()
    // CLAIM: (Cell X04) In the session: insert modify and delete, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER, C = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X04-');
        Seed('X04-B');
        Seed('X04-C');
        if StartAndWait('X04', Observer) then begin
            Observer.Observe('A', Format(V('X04-A')));
            Observer.Observe('B', Format(V('X04-B')));
            Observer.Observe('C', Format(V('X04-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Expect('C', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenModifySameRowThenError_ANoRow()
    // CLAIM: (Cell X05) In the session: insert then modify same row, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X05-');
        if StartAndWait('X05', Observer) then begin
            Observer.Observe('A', Format(V('X05-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenDeleteSameRowThenError_ANoRow()
    // CLAIM: (Cell X06) In the session: insert then delete same row, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X06-');
        if StartAndWait('X06', Observer) then begin
            Observer.Observe('A', Format(V('X06-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteThenInsertSameKeyThenError_ASTARTER()
    // CLAIM: (Cell X07) In the session: delete then insert same key, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X07-');
        Seed('X07-A');
        if StartAndWait('X07', Observer) then begin
            Observer.Observe('A', Format(V('X07-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyTwiceSameRowThenError_ASTARTER()
    // CLAIM: (Cell X08) In the session: modify twice same row, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X08-');
        Seed('X08-A');
        if StartAndWait('X08', Observer) then begin
            Observer.Observe('A', Format(V('X08-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyThenDeleteSameRowThenError_ASTARTER()
    // CLAIM: (Cell X09) In the session: modify then delete same row, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('X09-');
        Seed('X09-A');
        if StartAndWait('X09', Observer) then begin
            Observer.Observe('A', Format(V('X09-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CommitThenModifyThenError_ASTARTER()
    // CLAIM: (Cell C01) In the session: commit then modify, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C01-');
        Seed('C01-A');
        if StartAndWait('C01', Observer) then begin
            Observer.Observe('A', Format(V('C01-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CommitThenDeleteThenError_ASTARTER()
    // CLAIM: (Cell C02) In the session: commit then delete, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C02-');
        Seed('C02-A');
        if StartAndWait('C02', Observer) then begin
            Observer.Observe('A', Format(V('C02-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyThenCommitThenError_ASESSION()
    // CLAIM: (Cell C03) In the session: modify then commit, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C03-');
        Seed('C03-A');
        if StartAndWait('C03', Observer) then begin
            Observer.Observe('A', Format(V('C03-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteThenCommitThenError_ANoRow()
    // CLAIM: (Cell C04) In the session: delete then commit, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C04-');
        Seed('C04-A');
        if StartAndWait('C04', Observer) then begin
            Observer.Observe('A', Format(V('C04-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyCommitModifyThenError_ASESSIONBSTARTER()
    // CLAIM: (Cell C05) In the session: modify commit modify, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C05-');
        Seed('C05-A');
        Seed('C05-B');
        if StartAndWait('C05', Observer) then begin
            Observer.Observe('A', Format(V('C05-A')));
            Observer.Observe('B', Format(V('C05-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteCommitDeleteThenError_ANoRowBSTARTER()
    // CLAIM: (Cell C06) In the session: delete commit delete, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C06-');
        Seed('C06-A');
        Seed('C06-B');
        if StartAndWait('C06', Observer) then begin
            Observer.Observe('A', Format(V('C06-A')));
            Observer.Observe('B', Format(V('C06-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyCommitDeleteThenError_ASESSIONBSTARTER()
    // CLAIM: (Cell C07) In the session: modify commit delete, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C07-');
        Seed('C07-A');
        Seed('C07-B');
        if StartAndWait('C07', Observer) then begin
            Observer.Observe('A', Format(V('C07-A')));
            Observer.Observe('B', Format(V('C07-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteCommitModifyThenError_ANoRowBSTARTER()
    // CLAIM: (Cell C08) In the session: delete commit modify, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C08-');
        Seed('C08-A');
        Seed('C08-B');
        if StartAndWait('C08', Observer) then begin
            Observer.Observe('A', Format(V('C08-A')));
            Observer.Observe('B', Format(V('C08-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitDeleteSameRowThenError_ASESSION()
    // CLAIM: (Cell C09) In the session: insert commit delete same row, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C09-');
        if StartAndWait('C09', Observer) then begin
            Observer.Observe('A', Format(V('C09-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ThreeCommitsInsertsThenError_ASESSIONBSESSIONCSESSIONDNoRow()
    // CLAIM: (Cell C11) In the session: three commits inserts, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = SESSION, C = SESSION, D = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C11-');
        if StartAndWait('C11', Observer) then begin
            Observer.Observe('A', Format(V('C11-A')));
            Observer.Observe('B', Format(V('C11-B')));
            Observer.Observe('C', Format(V('C11-C')));
            Observer.Observe('D', Format(V('C11-D')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Expect('C', 'SESSION');
        Observer.Expect('D', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_FiveCommitsInsertsThenError_1SESSION2SESSION3SESSION4SESSION5SESSION6NoRow()
    // CLAIM: (Cell C12) In the session: five commits inserts, then Error; on BC 28.5 and 29.0 the starter then reads: 1 = SESSION, 2 = SESSION, 3 = SESSION, 4 = SESSION, 5 = SESSION, 6 = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C12-');
        if StartAndWait('C12', Observer) then begin
            Observer.Observe('1', Format(V('C12-1')));
            Observer.Observe('2', Format(V('C12-2')));
            Observer.Observe('3', Format(V('C12-3')));
            Observer.Observe('4', Format(V('C12-4')));
            Observer.Observe('5', Format(V('C12-5')));
            Observer.Observe('6', Format(V('C12-6')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('1', 'SESSION');
        Observer.Expect('2', 'SESSION');
        Observer.Expect('3', 'SESSION');
        Observer.Expect('4', 'SESSION');
        Observer.Expect('5', 'SESSION');
        Observer.Expect('6', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CommitsWithNothingBeforeInsertThenError_ANoRow()
    // CLAIM: (Cell C13) In the session: commits with nothing before insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C13-');
        if StartAndWait('C13', Observer) then begin
            Observer.Observe('A', Format(V('C13-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ThreeCommitsMixedWritesThenError_ASESSIONBNoRowCSESSIONDSTARTERESTARTERFNoRow()
    // CLAIM: (Cell C14) In the session: three commits mixed writes, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = <no row>, C = SESSION, D = STARTER, E = STARTER, F = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C14-');
        Seed('C14-A');
        Seed('C14-B');
        Seed('C14-D');
        Seed('C14-E');
        if StartAndWait('C14', Observer) then begin
            Observer.Observe('A', Format(V('C14-A')));
            Observer.Observe('B', Format(V('C14-B')));
            Observer.Observe('C', Format(V('C14-C')));
            Observer.Observe('D', Format(V('C14-D')));
            Observer.Observe('E', Format(V('C14-E')));
            Observer.Observe('F', Format(V('C14-F')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', '<no row>');
        Observer.Expect('C', 'SESSION');
        Observer.Expect('D', 'STARTER');
        Observer.Expect('E', 'STARTER');
        Observer.Expect('F', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_TenCommitsInLoopThenError_NRows10XNoRow()
    // CLAIM: (Cell C15) In the session: ten commits in loop, then Error; on BC 28.5 and 29.0 the starter then reads: n_rows = 10, X = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('C15-');
        if StartAndWait('C15', Observer) then begin
            Observer.Observe('n_rows', Format(CountRows('C15-*')));
            Observer.Observe('X', Format(V('C15-X')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('n_rows', '10');
        Observer.Expect('X', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertsIntoTwoTablesThenError_ANoRowBT2NoRow()
    // CLAIM: (Cell T01) In the session: inserts into two tables, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B_t2 = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('T01-');
        if StartAndWait('T01', Observer) then begin
            Observer.Observe('A', Format(V('T01-A')));
            Observer.Observe('B_t2', Format(V2('T01-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B_t2', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitInsertSecondTableThenError_ASESSIONBT2NoRow()
    // CLAIM: (Cell T02) In the session: insert commit insert second table, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B_t2 = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('T02-');
        if StartAndWait('T02', Observer) then begin
            Observer.Observe('A', Format(V('T02-A')));
            Observer.Observe('B_t2', Format(V2('T02-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B_t2', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertSecondTableCommitInsertFirstThenError_ANoRowBT2SESSION()
    // CLAIM: (Cell T03) In the session: insert second table commit insert first, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B_t2 = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('T03-');
        if StartAndWait('T03', Observer) then begin
            Observer.Observe('A', Format(V('T03-A')));
            Observer.Observe('B_t2', Format(V2('T03-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B_t2', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyAndDeleteInTwoTablesThenError_ASTARTERBT2STARTER()
    // CLAIM: (Cell T04) In the session: modify and delete in two tables, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B_t2 = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('T04-');
        Seed('T04-A');
        Seed2('T04-B');
        if StartAndWait('T04', Observer) then begin
            Observer.Observe('A', Format(V('T04-A')));
            Observer.Observe('B_t2', Format(V2('T04-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B_t2', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_TwoTablesCommitsAndMixedWritesThenError_ASESSIONCSTARTERBT2SESSIONDT2STARTER()
    // CLAIM: (Cell T05) In the session: two tables commits and mixed writes, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, C = STARTER, B_t2 = SESSION, D_t2 = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('T05-');
        Seed('T05-C');
        Seed2('T05-D');
        if StartAndWait('T05', Observer) then begin
            Observer.Observe('A', Format(V('T05-A')));
            Observer.Observe('C', Format(V('T05-C')));
            Observer.Observe('B_t2', Format(V2('T05-B')));
            Observer.Observe('D_t2', Format(V2('T05-D')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('C', 'STARTER');
        Observer.Expect('B_t2', 'SESSION');
        Observer.Expect('D_t2', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenGuardedRunCommitsThenError_ANoRowBNoRowCNoRow()
    // CLAIM: (Cell N01) In the session: insert then guarded run commits, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>, C = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N01-');
        if StartAndWait('N01', Observer) then begin
            Observer.Observe('A', Format(V('N01-A')));
            Observer.Observe('B', Format(V('N01-B')));
            Observer.Observe('C', Format(V('N01-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Expect('C', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenGuardedRunThenError_ANoRowBNoRow()
    // CLAIM: (Cell N02) In the session: insert then guarded run, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N02-');
        if StartAndWait('N02', Observer) then begin
            Observer.Observe('A', Format(V('N02-A')));
            Observer.Observe('B', Format(V('N02-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenGuardedRunFailsThenError_ANoRowBNoRowCNoRow()
    // CLAIM: (Cell N03) In the session: insert then guarded run fails, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>, C = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N03-');
        if StartAndWait('N03', Observer) then begin
            Observer.Observe('A', Format(V('N03-A')));
            Observer.Observe('B', Format(V('N03-B')));
            Observer.Observe('C', Format(V('N03-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Expect('C', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitGuardedRunThenError_ASESSIONBSESSION()
    // CLAIM: (Cell N04) In the session: insert commit guarded run, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N04-');
        if StartAndWait('N04', Observer) then begin
            Observer.Observe('A', Format(V('N04-A')));
            Observer.Observe('B', Format(V('N04-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenGuardedRunCommitsAndFailsThenError_ANoRowBNoRowCNoRow()
    // CLAIM: (Cell N05) In the session: insert then guarded run commits and fails, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>, C = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N05-');
        if StartAndWait('N05', Observer) then begin
            Observer.Observe('A', Format(V('N05-A')));
            Observer.Observe('B', Format(V('N05-B')));
            Observer.Observe('C', Format(V('N05-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Expect('C', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_GuardedRunCommitsThenInsertThenError_ANoRowBSESSION()
    // CLAIM: (Cell N06) In the session: guarded run commits then insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N06-');
        if StartAndWait('N06', Observer) then begin
            Observer.Observe('A', Format(V('N06-A')));
            Observer.Observe('B', Format(V('N06-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_GuardedRunInsertsThenInsertThenError_ANoRowBSESSION()
    // CLAIM: (Cell N07) In the session: guarded run inserts then insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N07-');
        if StartAndWait('N07', Observer) then begin
            Observer.Observe('A', Format(V('N07-A')));
            Observer.Observe('B', Format(V('N07-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_GuardedRunFailsThenInsertThenError_ANoRowBNoRow()
    // CLAIM: (Cell N08) In the session: guarded run fails then insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N08-');
        if StartAndWait('N08', Observer) then begin
            Observer.Observe('A', Format(V('N08-A')));
            Observer.Observe('B', Format(V('N08-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_GuardedRunCommitsAndFailsThenInsertThenError_ANoRowBNoRow()
    // CLAIM: (Cell N09) In the session: guarded run commits and fails then insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N09-');
        if StartAndWait('N09', Observer) then begin
            Observer.Observe('A', Format(V('N09-A')));
            Observer.Observe('B', Format(V('N09-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenUnguardedRunCommitsThenError_ASESSIONBSESSIONCNoRow()
    // CLAIM: (Cell N10) In the session: insert then unguarded run commits, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = SESSION, C = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N10-');
        if StartAndWait('N10', Observer) then begin
            Observer.Observe('A', Format(V('N10-A')));
            Observer.Observe('B', Format(V('N10-B')));
            Observer.Observe('C', Format(V('N10-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Expect('C', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenUnguardedRunThenError_ANoRowBNoRow()
    // CLAIM: (Cell N11) In the session: insert then unguarded run, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N11-');
        if StartAndWait('N11', Observer) then begin
            Observer.Observe('A', Format(V('N11-A')));
            Observer.Observe('B', Format(V('N11-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitTwoGuardedRunsThenError_ASESSIONBSESSIONBSESSION()
    // CLAIM: (Cell N12) In the session: insert commit two guarded runs, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = SESSION, B = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N12-');
        if StartAndWait('N12', Observer) then begin
            Observer.Observe('A', Format(V('N12-A')));
            Observer.Observe('B', Format(V('N12-B')));
            Observer.Observe('B', Format(V('N12X-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_GuardedRunsThenInsertThenError_ANoRowBSESSIONBSESSION()
    // CLAIM: (Cell N13) In the session: guarded runs then insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = SESSION, B = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('N13-');
        if StartAndWait('N13', Observer) then begin
            Observer.Observe('A', Format(V('N13-A')));
            Observer.Observe('B', Format(V('N13-B')));
            Observer.Observe('B', Format(V('N13X-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenGetWithoutRowThenError_ANoRow()
    // CLAIM: (Cell E01) In the session: insert then get without row, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('E01-');
        if StartAndWait('E01', Observer) then begin
            Observer.Observe('A', Format(V('E01-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenDivideByZeroThenError_ANoRow()
    // CLAIM: (Cell E02) In the session: insert then divide by zero, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('E02-');
        if StartAndWait('E02', Observer) then begin
            Observer.Observe('A', Format(V('E02-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenErrorWithTextVariableThenError_ANoRow()
    // CLAIM: (Cell E03) In the session: insert then error with text variable, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('E03-');
        if StartAndWait('E03', Observer) then begin
            Observer.Observe('A', Format(V('E03-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenErrorWithFormatTextThenError_ANoRow()
    // CLAIM: (Cell E04) In the session: insert then error with format text, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('E04-');
        if StartAndWait('E04', Observer) then begin
            Observer.Observe('A', Format(V('E04-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteAllThenError_ASTARTERBSTARTERCSTARTER()
    // CLAIM: (Cell O01) In the session: delete all, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = STARTER, C = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O01-');
        Seed('O01-A');
        Seed('O01-B');
        Seed('O01-C');
        if StartAndWait('O01', Observer) then begin
            Observer.Observe('A', Format(V('O01-A')));
            Observer.Observe('B', Format(V('O01-B')));
            Observer.Observe('C', Format(V('O01-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', 'STARTER');
        Observer.Expect('C', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyAllThenError_ASTARTERBSTARTERCSTARTER()
    // CLAIM: (Cell O02) In the session: modify all, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = STARTER, C = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O02-');
        Seed('O02-A');
        Seed('O02-B');
        Seed('O02-C');
        if StartAndWait('O02', Observer) then begin
            Observer.Observe('A', Format(V('O02-A')));
            Observer.Observe('B', Format(V('O02-B')));
            Observer.Observe('C', Format(V('O02-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', 'STARTER');
        Observer.Expect('C', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RenameThenError_ASTARTERBNoRow()
    // CLAIM: (Cell O03) In the session: rename, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O03-');
        Seed('O03-A');
        if StartAndWait('O03', Observer) then begin
            Observer.Observe('A', Format(V('O03-A')));
            Observer.Observe('B', Format(V('O03-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefInsertThenError_ANoRow()
    // CLAIM: (Cell O04) In the session: record ref insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O04-');
        if StartAndWait('O04', Observer) then begin
            Observer.Observe('A', Format(V('O04-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefModifyThenError_ASTARTER()
    // CLAIM: (Cell O05) In the session: record ref modify, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O05-');
        Seed('O05-A');
        if StartAndWait('O05', Observer) then begin
            Observer.Observe('A', Format(V('O05-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteThenError_ASTARTER()
    // CLAIM: (Cell O06) In the session: record ref delete, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O06-');
        Seed('O06-A');
        if StartAndWait('O06', Observer) then begin
            Observer.Observe('A', Format(V('O06-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteAllThenError_ASTARTERBSTARTER()
    // CLAIM: (Cell O07) In the session: record ref delete all, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O07-');
        Seed('O07-A');
        Seed('O07-B');
        if StartAndWait('O07', Observer) then begin
            Observer.Observe('A', Format(V('O07-A')));
            Observer.Observe('B', Format(V('O07-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefRenameThenError_ASTARTERBNoRow()
    // CLAIM: (Cell O08) In the session: record ref rename, then Error; on BC 28.5 and 29.0 the starter then reads: A = STARTER, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O08-');
        Seed('O08-A');
        if StartAndWait('O08', Observer) then begin
            Observer.Observe('A', Format(V('O08-A')));
            Observer.Observe('B', Format(V('O08-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'STARTER');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitRecordRefInsertThenError_ASESSIONBNoRow()
    // CLAIM: (Cell O09) In the session: insert commit record ref insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O09-');
        if StartAndWait('O09', Observer) then begin
            Observer.Observe('A', Format(V('O09-A')));
            Observer.Observe('B', Format(V('O09-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenRecordRefInsertThenError_ANoRowBNoRow()
    // CLAIM: (Cell O10) In the session: insert then record ref insert, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O10-');
        if StartAndWait('O10', Observer) then begin
            Observer.Observe('A', Format(V('O10-A')));
            Observer.Observe('B', Format(V('O10-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_TruncateThenError_TruncRows2()
    // CLAIM: (Cell P01) In the session: truncate, then Error; on BC 28.5 and 29.0 the starter then reads: trunc_rows = 2.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('P01-');
        TSeed('P01-A');
        TSeed('P01-B');
        if StartAndWait('P01', Observer) then begin
            Observer.Observe('trunc_rows', Format(TCount()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('trunc_rows', '2');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenTruncateThenError_ANoRowTruncRows2()
    // CLAIM: (Cell P02) In the session: insert then truncate, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, trunc_rows = 2.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('P02-');
        TSeed('P02-A');
        TSeed('P02-B');
        if StartAndWait('P02', Observer) then begin
            Observer.Observe('A', Format(V('P02-A')));
            Observer.Observe('trunc_rows', Format(TCount()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('trunc_rows', '2');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitTruncateThenError_ASESSIONTruncRows2()
    // CLAIM: (Cell P03) In the session: insert commit truncate, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, trunc_rows = 2.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('P03-');
        TSeed('P03-A');
        TSeed('P03-B');
        if StartAndWait('P03', Observer) then begin
            Observer.Observe('A', Format(V('P03-A')));
            Observer.Observe('trunc_rows', Format(TCount()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('trunc_rows', '2');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefTruncateThenError_TruncRows2()
    // CLAIM: (Cell P04) In the session: record ref truncate, then Error; on BC 28.5 and 29.0 the starter then reads: trunc_rows = 2.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('P04-');
        TSeed('P04-A');
        TSeed('P04-B');
        if StartAndWait('P04', Observer) then begin
            Observer.Observe('trunc_rows', Format(TCount()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('trunc_rows', '2');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenAddLinkToNewRowThenError_ANoRowLinksA0()
    // CLAIM: (Cell L01) In the session: insert then add link to new row, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, links_A = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L01-');
        if StartAndWait('L01', Observer) then begin
            Observer.Observe('A', Format(V('L01-A')));
            Observer.Observe('links_A', Format(LinkCnt('L01-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('links_A', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_AddLinkToCommittedRowThenError_BSTARTERLinksB0()
    // CLAIM: (Cell L02) In the session: add link to committed row, then Error; on BC 28.5 and 29.0 the starter then reads: B = STARTER, links_B = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L02-');
        Seed('L02-B');
        if StartAndWait('L02', Observer) then begin
            Observer.Observe('B', Format(V('L02-B')));
            Observer.Observe('links_B', Format(LinkCnt('L02-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitAddLinkThenError_ASESSIONBSTARTERLinksB0()
    // CLAIM: (Cell L03) In the session: insert commit add link, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = STARTER, links_B = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L03-');
        Seed('L03-B');
        if StartAndWait('L03', Observer) then begin
            Observer.Observe('A', Format(V('L03-A')));
            Observer.Observe('B', Format(V('L03-B')));
            Observer.Observe('links_B', Format(LinkCnt('L03-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_AddLinkThenCommitThenError_BSTARTERLinksB1()
    // CLAIM: (Cell L04) In the session: add link then commit, then Error; on BC 28.5 and 29.0 the starter then reads: B = STARTER, links_B = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L04-');
        Seed('L04-B');
        if StartAndWait('L04', Observer) then begin
            Observer.Observe('B', Format(V('L04-B')));
            Observer.Observe('links_B', Format(LinkCnt('L04-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenDeleteLinksThenError_ANoRowBSTARTERLinksB1()
    // CLAIM: (Cell L05) In the session: insert then delete links, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER, links_B = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L05-');
        Seed('L05-B');
        SeedLink('L05-B');
        if StartAndWait('L05', Observer) then begin
            Observer.Observe('A', Format(V('L05-A')));
            Observer.Observe('B', Format(V('L05-B')));
            Observer.Observe('links_B', Format(LinkCnt('L05-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteLinkThenError_BSTARTERLinksB1()
    // CLAIM: (Cell L06) In the session: delete link, then Error; on BC 28.5 and 29.0 the starter then reads: B = STARTER, links_B = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L06-');
        Seed('L06-B');
        SeedLink('L06-B');
        if StartAndWait('L06', Observer) then begin
            Observer.Observe('B', Format(V('L06-B')));
            Observer.Observe('links_B', Format(LinkCnt('L06-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CopyLinksThenError_BSTARTERCSTARTERLinksB1LinksC0()
    // CLAIM: (Cell L07) In the session: copy links, then Error; on BC 28.5 and 29.0 the starter then reads: B = STARTER, C = STARTER, links_B = 1, links_C = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L07-');
        Seed('L07-B');
        Seed('L07-C');
        SeedLink('L07-B');
        if StartAndWait('L07', Observer) then begin
            Observer.Observe('B', Format(V('L07-B')));
            Observer.Observe('C', Format(V('L07-C')));
            Observer.Observe('links_B', Format(LinkCnt('L07-B')));
            Observer.Observe('links_C', Format(LinkCnt('L07-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('C', 'STARTER');
        Observer.Expect('links_B', '1');
        Observer.Expect('links_C', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefAddLinkThenError_BSTARTERLinksB0()
    // CLAIM: (Cell L08) In the session: record ref add link, then Error; on BC 28.5 and 29.0 the starter then reads: B = STARTER, links_B = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L08-');
        Seed('L08-B');
        if StartAndWait('L08', Observer) then begin
            Observer.Observe('B', Format(V('L08-B')));
            Observer.Observe('links_B', Format(LinkCnt('L08-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteLinksThenError_BSTARTERLinksB1()
    // CLAIM: (Cell L09) In the session: record ref delete links, then Error; on BC 28.5 and 29.0 the starter then reads: B = STARTER, links_B = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L09-');
        Seed('L09-B');
        SeedLink('L09-B');
        if StartAndWait('L09', Observer) then begin
            Observer.Observe('B', Format(V('L09-B')));
            Observer.Observe('links_B', Format(LinkCnt('L09-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefCopyLinksThenError_BSTARTERCSTARTERLinksB1LinksC0()
    // CLAIM: (Cell L10) In the session: record ref copy links, then Error; on BC 28.5 and 29.0 the starter then reads: B = STARTER, C = STARTER, links_B = 1, links_C = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L10-');
        Seed('L10-B');
        Seed('L10-C');
        SeedLink('L10-B');
        if StartAndWait('L10', Observer) then begin
            Observer.Observe('B', Format(V('L10-B')));
            Observer.Observe('C', Format(V('L10-C')));
            Observer.Observe('links_B', Format(LinkCnt('L10-B')));
            Observer.Observe('links_C', Format(LinkCnt('L10-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('C', 'STARTER');
        Observer.Expect('links_B', '1');
        Observer.Expect('links_C', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenCreateTaskThenError_ANoRowTasks0()
    // CLAIM: (Cell K01) In the session: insert then create task, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, tasks = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('K01-');
        ResetTasks();
        if StartAndWait('K01', Observer) then begin
            Observer.Observe('A', Format(V('K01-A')));
            Observer.Observe('tasks', Format(TaskCnt()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('tasks', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CreateTaskThenError_Tasks0()
    // CLAIM: (Cell K02) In the session: create task, then Error; on BC 28.5 and 29.0 the starter then reads: tasks = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('K02-');
        ResetTasks();
        if StartAndWait('K02', Observer) then begin
            Observer.Observe('tasks', Format(TaskCnt()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('tasks', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitCreateTaskThenError_ASESSIONTasks0()
    // CLAIM: (Cell K03) In the session: insert commit create task, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, tasks = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('K03-');
        ResetTasks();
        if StartAndWait('K03', Observer) then begin
            Observer.Observe('A', Format(V('K03-A')));
            Observer.Observe('tasks', Format(TaskCnt()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('tasks', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CreateTaskThenCommitThenError_Tasks1()
    // CLAIM: (Cell K04) In the session: create task then commit, then Error; on BC 28.5 and 29.0 the starter then reads: tasks = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('K04-');
        ResetTasks();
        if StartAndWait('K04', Observer) then begin
            Observer.Observe('tasks', Format(TaskCnt()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('tasks', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CancelTaskThenError_Tasks1()
    // CLAIM: (Cell K05) In the session: cancel task, then Error; on BC 28.5 and 29.0 the starter then reads: tasks = 1.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('K05-');
        ResetTasks();
        SeedTask();
        if StartAndWait('K05', Observer) then begin
            Observer.Observe('tasks', Format(TaskCnt()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('tasks', '1');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertWithMediaThenError_RowNoRowTenantMediaDelta0()
    // CLAIM: (Cell Q01) In the session: insert with media, then Error; on BC 28.5 and 29.0 the starter then reads: row = <no row>, tenant_media_delta = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('Q01-');
        MediaBase();
        if StartAndWait('Q01', Observer) then begin
            Observer.Observe('row', Format(VM('Q01-A')));
            Observer.Observe('tenant_media_delta', Format(MediaDelta()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('row', '<no row>');
        Observer.Expect('tenant_media_delta', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitImportMediaThenError_RowRowMediaNoTenantMediaDelta0()
    // CLAIM: (Cell Q02) In the session: insert commit import media, then Error; on BC 28.5 and 29.0 the starter then reads: row = row, media No, tenant_media_delta = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('Q02-');
        MediaBase();
        if StartAndWait('Q02', Observer) then begin
            Observer.Observe('row', Format(VM('Q02-A')));
            Observer.Observe('tenant_media_delta', Format(MediaDelta()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('row', 'row, media No');
        Observer.Expect('tenant_media_delta', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenIsolatedStorageSetThenError_ANoRowIsoI01No()
    // CLAIM: (Cell I01) In the session: insert then isolated storage set, then Error; on BC 28.5 and 29.0 the starter then reads: A = <no row>, iso_I01 = No.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('I01-');
        IsoReset();
        if StartAndWait('I01', Observer) then begin
            Observer.Observe('A', Format(V('I01-A')));
            Observer.Observe('iso_I01', Format(IsoHas('BGR-I01', DataScope::Module)));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('iso_I01', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_IsolatedStorageSetThenError_IsoI02No()
    // CLAIM: (Cell I02) In the session: isolated storage set, then Error; on BC 28.5 and 29.0 the starter then reads: iso_I02 = No.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('I02-');
        IsoReset();
        if StartAndWait('I02', Observer) then begin
            Observer.Observe('iso_I02', Format(IsoHas('BGR-I02', DataScope::Module)));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('iso_I02', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitIsolatedStorageSetThenError_ASESSIONIsoI03No()
    // CLAIM: (Cell I03) In the session: insert commit isolated storage set, then Error; on BC 28.5 and 29.0 the starter then reads: A = SESSION, iso_I03 = No.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('I03-');
        IsoReset();
        if StartAndWait('I03', Observer) then begin
            Observer.Observe('A', Format(V('I03-A')));
            Observer.Observe('iso_I03', Format(IsoHas('BGR-I03', DataScope::Module)));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('iso_I03', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_IsolatedStorageSetThenCommitThenError_IsoI04Yes()
    // CLAIM: (Cell I04) In the session: isolated storage set then commit, then Error; on BC 28.5 and 29.0 the starter then reads: iso_I04 = Yes.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('I04-');
        IsoReset();
        if StartAndWait('I04', Observer) then begin
            Observer.Observe('iso_I04', Format(IsoHas('BGR-I04', DataScope::Module)));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('iso_I04', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_IsolatedStorageDeleteThenError_IsoI05Yes()
    // CLAIM: (Cell I05) In the session: isolated storage delete, then Error; on BC 28.5 and 29.0 the starter then reads: iso_I05 = Yes.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('I05-');
        IsoReset();
        IsolatedStorage.Set('BGR-I05', 'v', DataScope::Module);
        Commit();
        if StartAndWait('I05', Observer) then begin
            Observer.Observe('iso_I05', Format(IsoHas('BGR-I05', DataScope::Module)));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('iso_I05', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_IsolatedStorageSetCompanyAndUserThenError_IsoCompanyNoIsoUserNo()
    // CLAIM: (Cell I06) In the session: isolated storage set company and user, then Error; on BC 28.5 and 29.0 the starter then reads: iso_company = No, iso_user = No.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('I06-');
        IsoReset();
        if StartAndWait('I06', Observer) then begin
            Observer.Observe('iso_company', Format(IsoHas('BGR-I06C', DataScope::Company)));
            Observer.Observe('iso_user', Format(IsoHas('BGR-I06U', DataScope::User)));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('iso_company', 'No');
        Observer.Expect('iso_user', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_TwoInsertsAutoIncrementThenError_AutoGap3()
    // CLAIM: (Cell A01) In the session: two inserts auto increment, then Error; on BC 28.5 and 29.0 the starter then reads: auto_gap = 3.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('A01-');
        AutoBase();
        if StartAndWait('A01', Observer) then begin
            Observer.Observe('auto_gap', Format(AutoGap()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('auto_gap', '3');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertCommitInsertAutoIncrementThenError_AutoGap3()
    // CLAIM: (Cell A02) In the session: insert commit insert auto increment, then Error; on BC 28.5 and 29.0 the starter then reads: auto_gap = 3.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('A02-');
        AutoBase();
        if StartAndWait('A02', Observer) then begin
            Observer.Observe('auto_gap', Format(AutoGap()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('auto_gap', '3');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyTwoRowsCommitThenError_ASESSIONBSESSION()
    // CLAIM: (Cell M01c) Control of M01, in the session: modify two rows commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('M01c-');
        Seed('M01c-A');
        Seed('M01c-B');
        if StartAndWait('M01c', Observer) then begin
            Observer.Observe('A', Format(V('M01c-A')));
            Observer.Observe('B', Format(V('M01c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteTwoRowsCommitThenError_ANoRowBNoRow()
    // CLAIM: (Cell D01c) Control of D01, in the session: delete two rows commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('D01c-');
        Seed('D01c-A');
        Seed('D01c-B');
        if StartAndWait('D01c', Observer) then begin
            Observer.Observe('A', Format(V('D01c-A')));
            Observer.Observe('B', Format(V('D01c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteAllCommitThenError_ANoRowBNoRowCNoRow()
    // CLAIM: (Cell O01c) Control of O01, in the session: delete all commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>, C = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O01c-');
        Seed('O01c-A');
        Seed('O01c-B');
        Seed('O01c-C');
        if StartAndWait('O01c', Observer) then begin
            Observer.Observe('A', Format(V('O01c-A')));
            Observer.Observe('B', Format(V('O01c-B')));
            Observer.Observe('C', Format(V('O01c-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Expect('C', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_ModifyAllCommitThenError_ASESSIONBSESSIONCSESSION()
    // CLAIM: (Cell O02c) Control of O02, in the session: modify all commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = SESSION, C = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O02c-');
        Seed('O02c-A');
        Seed('O02c-B');
        Seed('O02c-C');
        if StartAndWait('O02c', Observer) then begin
            Observer.Observe('A', Format(V('O02c-A')));
            Observer.Observe('B', Format(V('O02c-B')));
            Observer.Observe('C', Format(V('O02c-C')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'SESSION');
        Observer.Expect('C', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RenameCommitThenError_ANoRowBSTARTER()
    // CLAIM: (Cell O03c) Control of O03, in the session: rename commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O03c-');
        Seed('O03c-A');
        if StartAndWait('O03c', Observer) then begin
            Observer.Observe('A', Format(V('O03c-A')));
            Observer.Observe('B', Format(V('O03c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefModifyCommitThenError_ASESSION()
    // CLAIM: (Cell O05c) Control of O05, in the session: record ref modify commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = SESSION.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O05c-');
        Seed('O05c-A');
        if StartAndWait('O05c', Observer) then begin
            Observer.Observe('A', Format(V('O05c-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteCommitThenError_ANoRow()
    // CLAIM: (Cell O06c) Control of O06, in the session: record ref delete commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O06c-');
        Seed('O06c-A');
        if StartAndWait('O06c', Observer) then begin
            Observer.Observe('A', Format(V('O06c-A')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteAllCommitThenError_ANoRowBNoRow()
    // CLAIM: (Cell O07c) Control of O07, in the session: record ref delete all commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = <no row>.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O07c-');
        Seed('O07c-A');
        Seed('O07c-B');
        if StartAndWait('O07c', Observer) then begin
            Observer.Observe('A', Format(V('O07c-A')));
            Observer.Observe('B', Format(V('O07c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', '<no row>');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefRenameCommitThenError_ANoRowBSTARTER()
    // CLAIM: (Cell O08c) Control of O08, in the session: record ref rename commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = <no row>, B = STARTER.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('O08c-');
        Seed('O08c-A');
        if StartAndWait('O08c', Observer) then begin
            Observer.Observe('A', Format(V('O08c-A')));
            Observer.Observe('B', Format(V('O08c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', '<no row>');
        Observer.Expect('B', 'STARTER');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_TruncateCommitThenError_TruncRows0()
    // CLAIM: (Cell P01c) Control of P01, in the session: truncate commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: trunc_rows = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('P01c-');
        TSeed('P01c-A');
        TSeed('P01c-B');
        if StartAndWait('P01c', Observer) then begin
            Observer.Observe('trunc_rows', Format(TCount()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('trunc_rows', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefTruncateCommitThenError_TruncRows0()
    // CLAIM: (Cell P04c) Control of P04, in the session: record ref truncate commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: trunc_rows = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('P04c-');
        TSeed('P04c-A');
        TSeed('P04c-B');
        if StartAndWait('P04c', Observer) then begin
            Observer.Observe('trunc_rows', Format(TCount()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('trunc_rows', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_InsertThenDeleteLinksCommitThenError_ASESSIONBSTARTERLinksB0()
    // CLAIM: (Cell L05c) Control of L05, in the session: insert then delete links commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: A = SESSION, B = STARTER, links_B = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L05c-');
        Seed('L05c-B');
        SeedLink('L05c-B');
        if StartAndWait('L05c', Observer) then begin
            Observer.Observe('A', Format(V('L05c-A')));
            Observer.Observe('B', Format(V('L05c-B')));
            Observer.Observe('links_B', Format(LinkCnt('L05c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('A', 'SESSION');
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_DeleteLinkCommitThenError_BSTARTERLinksB0()
    // CLAIM: (Cell L06c) Control of L06, in the session: delete link commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: B = STARTER, links_B = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L06c-');
        Seed('L06c-B');
        SeedLink('L06c-B');
        if StartAndWait('L06c', Observer) then begin
            Observer.Observe('B', Format(V('L06c-B')));
            Observer.Observe('links_B', Format(LinkCnt('L06c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_RecordRefDeleteLinksCommitThenError_BSTARTERLinksB0()
    // CLAIM: (Cell L09c) Control of L09, in the session: record ref delete links commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: B = STARTER, links_B = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('L09c-');
        Seed('L09c-B');
        SeedLink('L09c-B');
        if StartAndWait('L09c', Observer) then begin
            Observer.Observe('B', Format(V('L09c-B')));
            Observer.Observe('links_B', Format(LinkCnt('L09c-B')));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('B', 'STARTER');
        Observer.Expect('links_B', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_CancelTaskCommitThenError_Tasks0()
    // CLAIM: (Cell K05c) Control of K05, in the session: cancel task commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: tasks = 0.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('K05c-');
        ResetTasks();
        SeedTask();
        if StartAndWait('K05c', Observer) then begin
            Observer.Observe('tasks', Format(TaskCnt()));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('tasks', '0');
        Observer.Verify();
    end;

    [Test]
    procedure Session_StartSession_IsolatedStorageDeleteCommitThenError_IsoI05No()
    // CLAIM: (Cell I05c) Control of I05, in the session: isolated storage delete commit (the same work, then Commit), then Error, so the step is seen to take effect; on BC 28.5 and 29.0 the starter then reads: iso_I05 = No.
    var
        Observer: Codeunit "Probe Observer";
    begin
        Reset('I05c-');
        IsoReset();
        IsolatedStorage.Set('BGR-I05', 'v', DataScope::Module);
        Commit();
        if StartAndWait('I05c', Observer) then begin
            Observer.Observe('iso_I05', Format(IsoHas('BGR-I05', DataScope::Module)));
        end;
        if HarnessRefused then begin
            Observer.Discard();
            exit;
        end;
        ExpectStartedAndEnded(Observer);
        Observer.Expect('iso_I05', 'No');
        Observer.Verify();
    end;


    local procedure Reset(Prefix: Text)
    var
        Row: Record "BGR Row";
        Row2: Record "BGR Row 2";
        Med: Record "BGR Media";
        Auto: Record "BGR Auto";
        Tr: Record "BGR Trunc";
    begin
        Tr.DeleteAll();
        Row.SetFilter("Key", Prefix + '*');
        Row.DeleteAll();
        Row2.SetFilter("Key", Prefix + '*');
        Row2.DeleteAll();
        Med.SetFilter("Key", Prefix + '*');
        Med.DeleteAll();
        Commit();
    end;

    local procedure Seed(RowKey: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row."Key" := RowKey;
        Row.Value := 'STARTER';
        Row.Insert();
        Commit();
    end;

    local procedure TSeed(RowKey: Code[30])
    var
        Tr: Record "BGR Trunc";
    begin
        Tr."Key" := RowKey;
        Tr.Insert();
        Commit();
    end;

    local procedure TCount(): Integer
    var
        Tr: Record "BGR Trunc";
    begin
        exit(Tr.Count());
    end;

    local procedure Seed2(RowKey: Code[30])
    var
        Row: Record "BGR Row 2";
    begin
        Row."Key" := RowKey;
        Row.Value := 'STARTER';
        Row.Insert();
        Commit();
    end;

    local procedure SeedLink(RowKey: Code[30])
    var
        Row: Record "BGR Row";
    begin
        Row.Get(RowKey);
        Row.AddLink('https://starter.example/' + RowKey, 'starter');
        Commit();
    end;

    local procedure V(RowKey: Code[30]): Text
    var
        Row: Record "BGR Row";
    begin
        if not Row.Get(RowKey) then
            exit('<no row>');
        exit(Row.Value);
    end;

    local procedure V2(RowKey: Code[30]): Text
    var
        Row: Record "BGR Row 2";
    begin
        if not Row.Get(RowKey) then
            exit('<no row>');
        exit(Row.Value);
    end;

    local procedure VM(RowKey: Code[30]): Text
    var
        Row: Record "BGR Media";
    begin
        if not Row.Get(RowKey) then
            exit('<no row>');
        exit('row, media ' + Format(Row.Pic.HasValue()));
    end;

    local procedure CountRows(Pattern: Text): Integer
    var
        Row: Record "BGR Row";
    begin
        Row.SetFilter("Key", Pattern);
        exit(Row.Count());
    end;

    local procedure LinkCnt(RowKey: Code[30]): Integer
    var
        Row: Record "BGR Row";
        RecLink: Record "Record Link";
    begin
        Row."Key" := RowKey;
        RecLink.SetRange("Record ID", Row.RecordId());
        exit(RecLink.Count());
    end;

    local procedure ResetTasks()
    var
        Task: Record "Scheduled Task";
    begin
        Task.SetRange("Run Codeunit", Codeunit::"BGR Noop");
        if Task.FindSet() then
            repeat
                TaskScheduler.CancelTask(Task.ID);
            until Task.Next() = 0;
        Commit();
    end;

    local procedure SeedTask()
    begin
        TaskScheduler.CreateTask(Codeunit::"BGR Noop", 0, true, CompanyName(), CreateDateTime(CalcDate('<+30D>', Today()), 120000T));
        Commit();
    end;

    local procedure TaskCnt(): Integer
    var
        Task: Record "Scheduled Task";
    begin
        Task.SetRange("Run Codeunit", Codeunit::"BGR Noop");
        exit(Task.Count());
    end;

    local procedure MediaBase()
    var
        Base: Record "BGR Media Base";
        Tm: Record "Tenant Media";
    begin
        Base.DeleteAll();
        Base.Id := 1;
        Base.N := Tm.Count();
        Base.Insert();
        Commit();
    end;

    local procedure MediaDelta(): Integer
    var
        Base: Record "BGR Media Base";
        Tm: Record "Tenant Media";
    begin
        Base.Get(1);
        exit(Tm.Count() - Base.N);
    end;

    local procedure IsoReset()
    var
        K: Text;
    begin
        foreach K in IsoKeys() do begin
            if IsolatedStorage.Contains(K, DataScope::Module) then
                IsolatedStorage.Delete(K, DataScope::Module);
            if IsolatedStorage.Contains(K, DataScope::Company) then
                IsolatedStorage.Delete(K, DataScope::Company);
            if IsolatedStorage.Contains(K, DataScope::User) then
                IsolatedStorage.Delete(K, DataScope::User);
        end;
        Commit();
    end;

    local procedure IsoKeys() Keys: List of [Text]
    begin
        Keys.Add('BGR-I01');
        Keys.Add('BGR-I02');
        Keys.Add('BGR-I03');
        Keys.Add('BGR-I04');
        Keys.Add('BGR-I05');
        Keys.Add('BGR-I06C');
        Keys.Add('BGR-I06U');
    end;

    local procedure IsoHas(IsoKey: Text; Scope: DataScope): Text
    begin
        exit(Format(IsolatedStorage.Contains(IsoKey, Scope)));
    end;

    local procedure SeqReset(Name: Text)
    begin
        if NumberSequence.Exists(Name) then
            NumberSequence.Delete(Name);
        Commit();
    end;

    local procedure SeqSeed(Name: Text)
    begin
        NumberSequence.Insert(Name);
        Commit();
    end;

    local procedure SeqState(Name: Text): Text
    begin
        exit('exists ' + Format(NumberSequence.Exists(Name)));
    end;

    local procedure SeqNext(Name: Text): Text
    begin
        if not NumberSequence.Exists(Name) then
            exit('<no sequence>');
        exit('next ' + Format(NumberSequence.Next(Name)));
    end;

    local procedure AutoBase()
    var
        Auto: Record "BGR Auto";
        Base: Record "BGR Media Base";
    begin
        Auto.Note := 'STARTER';
        Auto.Insert();
        Base.DeleteAll();
        Base.Id := 2;
        Base.N := Auto.Id;
        Base.Insert();
        Commit();
    end;

    local procedure AutoGap(): Integer
    var
        Auto: Record "BGR Auto";
        Base: Record "BGR Media Base";
    begin
        Base.Get(2);
        Auto.Note := 'AFTER';
        Auto.Insert();
        exit(Auto.Id - Base.N);
    end;

    local procedure StartAndWait(Scenario: Code[30]; var Observer: Codeunit "Probe Observer"): Boolean
    var
        Row: Record "BGR Row";
        SessionId: Integer;
        Started: Boolean;
        Tries: Integer;
    begin
        Row."Key" := Scenario;
        ClearLastError();
        Started := TryStart(SessionId, Row);
        Observer.Observe('start_ok', Format(Started));
        Observer.ObserveError('start');
        if not Started then begin
            HarnessRefused := GetLastErrorCode() = 'TestStartSessionNotAllowed';
            exit(false);
        end;
        while Session.IsSessionActive(SessionId) and (Tries < 300) do begin
            Sleep(100);
            Tries += 1;
        end;
        Observer.Observe('session_ended', Format(not Session.IsSessionActive(SessionId)));
        exit(true);
    end;

    [TryFunction]
    local procedure TryStart(var SessionId: Integer; var Row: Record "BGR Row")
    begin
        Session.StartSession(SessionId, Codeunit::"BGR Worker", CompanyName(), Row);
    end;


    // RQ_D03 (codeunits/run-onrun/RqIsolationModes.al), BC 28+: the session starts and ends within the wait.
    local procedure ExpectStartedAndEnded(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Expect('start_ok', 'Yes');
        Observer.Expect('start|text', '');
        Observer.Expect('start|code', '');
        Observer.Expect('session_ended', 'Yes');
    end;

    // RQ_D03's #else branch, BC 27 under 130450: StartSession is refused.
    local procedure ExpectRefused(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Expect('start_ok', 'No');
        Observer.Expect('start|text', 'Sessions can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled.');
        Observer.Expect('start|code', 'TestStartSessionNotAllowed');
    end;
}
