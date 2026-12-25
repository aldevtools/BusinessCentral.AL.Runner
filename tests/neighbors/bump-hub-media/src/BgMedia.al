table 50110 "BHT Md Row"
{
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 50111 "BHT Md Blob"
{
    fields
    {
        field(1; PK; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; PK) { Clustered = true; } }
}

codeunit 50110 "BHT Media Worker"
{
    TableNo = "BHT Md Row";

    trigger OnRun()
    var
        Row: Record "BHT Md Row";
        Temp: Record "BHT Md Row" temporary;
        C: Code[30];
        T: Text;
        M: Text;
        D: Text;
    begin
        C := Rec."Key";
        T := CopyStr(C, 1, 1);
        M := CopyStr(C, 2, 1);
        D := CopyStr(C, 3, 1);
        case D of
            'N':
                begin
                    Row."Key" := C;
                    Import(Row, T, M, C);
                    Row.Insert();
                end;
            'X':
                begin
                    Row."Key" := C;
                    Import(Row, T, M, C);
                    Import(Row, T, M, C);
                    Row.Insert();
                end;
            'G', 'R':
                begin
                    Row.Get(C);
                    Import(Row, T, M, C);
                    Row.Modify();
                end;
            'U', 'Q':
                begin
                    Row.Get(C);
                    Import(Row, T, M, C);
                end;
            'V':
                begin
                    Row."Key" := C;
                    Import(Row, T, M, C);
                end;
            'T':
                begin
                    Temp."Key" := C;
                    Import(Temp, T, M, C);
                    Temp.Insert();
                end;
            'W':
                begin
                    Temp."Key" := C;
                    Import(Temp, T, M, C);
                end;
        end;
        if CopyStr(C, 4, 1) = 'E' then
            Error('the session fails on purpose');
    end;

    local procedure Import(var Row: Record "BHT Md Row"; T: Text; M: Text; Desc: Text)
    var
        Tmp: Record "BHT Md Blob" temporary;
        OutS: OutStream;
        InS: InStream;
        F: File;
        Path: Text;
    begin
        if M = 'S' then begin
            Tmp.Data.CreateOutStream(OutS);
            OutS.WriteText('media ' + Desc);
            Tmp.Insert();
            Tmp.CalcFields(Data);
            Tmp.Data.CreateInStream(InS);
            if T = 'M' then
                Row.Pic.ImportStream(InS, Desc)
            else
                Row.Pics.ImportStream(InS, Desc);
        end else begin
            Path := TemporaryPath() + 'sesbgmd' + Desc + '.jpg';
            if Exists(Path) then
                Erase(Path);
            F.Create(Path);
            F.CreateOutStream(OutS);
            WriteJpeg(OutS);
            F.Close();
            if T = 'M' then
                Row.Pic.ImportFile(Path, Desc)
            else
                Row.Pics.ImportFile(Path, Desc);
        end;
    end;

    // The frame header alone: the runner reads the size from it.
    local procedure WriteJpeg(var OutS: OutStream)
    var
        B: Byte;
    begin
        B := 255;
        OutS.Write(B);
        B := 216;
        OutS.Write(B);
        B := 255;
        OutS.Write(B);
        B := 192;
        OutS.Write(B);
        B := 0;
        OutS.Write(B);
        B := 11;
        OutS.Write(B);
        B := 8;
        OutS.Write(B);
        B := 0;
        OutS.Write(B);
        B := 1;
        OutS.Write(B);
        B := 0;
        OutS.Write(B);
        B := 1;
        OutS.Write(B);
        B := 1;
        OutS.Write(B);
        B := 1;
        OutS.Write(B);
        B := 17;
        OutS.Write(B);
        B := 0;
        OutS.Write(B);
        B := 255;
        OutS.Write(B);
        B := 217;
        OutS.Write(B);
    end;
}

codeunit 50111 "BHT Media Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    // The clean-end controls run first: after a test main does not run, main flags every later one.
    [Test]
    procedure MSNC()
    begin
        Cell('MSNC', '0|1|1|Yes|0');
    end;

    [Test]
    procedure PSGC()
    begin
        Cell('PSGC', '1|1|1|No|2');
    end;

    [Test]
    procedure MSNE()
    begin
        Cell('MSNE', '0|0|0|No|0');
    end;

    [Test]
    procedure MSGE()
    begin
        Cell('MSGE', '0|0|1|No|0');
    end;

    [Test]
    procedure MSUE()
    begin
        Cell('MSUE', '0|0|1|No|0');
    end;

    [Test]
    procedure MSVE()
    begin
        Cell('MSVE', '0|0|0|No|0');
    end;

    [Test]
    procedure MSTE()
    begin
        Cell('MSTE', '0|0|0|No|0');
    end;

    [Test]
    procedure MSWE()
    begin
        Cell('MSWE', '0|0|0|No|0');
    end;

    [Test]
    procedure MSRE()
    begin
        Cell('MSRE', '1|0|1|Yes|0');
    end;

    [Test]
    procedure MSQE()
    begin
        Cell('MSQE', '1|0|1|Yes|0');
    end;

    [Test]
    procedure MSXE()
    begin
        Cell('MSXE', '0|0|0|No|0');
    end;

    [Test]
    procedure MFNE()
    begin
        Cell('MFNE', '0|0|0|No|0');
    end;

    [Test]
    procedure MFVE()
    begin
        Cell('MFVE', '0|0|0|No|0');
    end;

    [Test]
    procedure MFWE()
    begin
        Cell('MFWE', '0|0|0|No|0');
    end;

    [Test]
    procedure PSNE()
    begin
        Cell('PSNE', '0|0|0|No|0');
    end;

    [Test]
    procedure PSGE()
    begin
        Cell('PSGE', '1|0|1|No|1');
    end;

    [Test]
    procedure PSUE()
    begin
        Cell('PSUE', '1|0|1|No|1');
    end;

    [Test]
    procedure PSVE()
    begin
        Cell('PSVE', '0|0|0|No|0');
    end;

    [Test]
    procedure PSWE()
    begin
        Cell('PSWE', '0|0|0|No|0');
    end;

    [Test]
    procedure PSXE()
    begin
        Cell('PSXE', '0|0|0|No|0');
    end;

    [Test]
    procedure PFGE()
    begin
        Cell('PFGE', '1|0|1|No|1');
    end;

    // An import into a Media Resources row, which stays out of Tenant Media: not served.
    [Test]
    procedure ImportOutsideTenantMedia_Error_NotServed()
    begin
        Run('OUTSIDE');
    end;

    local procedure Run(C: Code[30])
    var
        Arg: Record "BHT Md Row";
        Id: Integer;
    begin
        Commit();
        Arg."Key" := C;
        if not StartSession(Id, Codeunit::"BHT Media Refused", CompanyName(), Arg) then
            Error('StartSession returned false');
        while Session.IsSessionActive(Id) do
            Sleep(200);
    end;

    local procedure Cell(C: Code[30]; Expected: Text)
    var
        Row: Record "BHT Md Row";
        Arg: Record "BHT Md Row";
        Media: Record "Tenant Media";
        Old: Record "Tenant Media";
        SessionId: Integer;
        InSet: Integer;
        Actual: Text;
    begin
        Row.DeleteAll();
        if CopyStr(C, 3, 1) in ['G', 'U', 'R', 'Q'] then
            InsertCommittedRow(C);
        Commit();
        Arg."Key" := C;
        if not StartSession(SessionId, Codeunit::"BHT Media Worker", CompanyName(), Arg) then
            Error('StartSession returned false');
        while Session.IsSessionActive(SessionId) do
            Sleep(200);
        SelectLatestVersion();
        Old.SetRange(Description, 'before' + C);
        Media.SetRange(Description, C);
        if Row.Get(C) then
            InSet := Row.Pics.Count();
        Actual := StrSubstNo('%1|%2|%3|%4|%5', Old.Count(), Media.Count(), Row.Count(), Row.Pic.HasValue(), InSet);
        if Actual <> Expected then
            Error('%1: expected %2, got %3', C, Expected, Actual);
    end;

    // The committed row of the G, U, R and Q cells: a MediaSet cell's set and an R or Q cell's Media field hold one media.
    local procedure InsertCommittedRow(C: Code[30])
    var
        Row: Record "BHT Md Row";
        Tmp: Record "BHT Md Blob" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Row."Key" := C;
        Tmp.Data.CreateOutStream(OutS);
        OutS.WriteText('before ' + C);
        Tmp.Insert();
        Tmp.CalcFields(Data);
        Tmp.Data.CreateInStream(InS);
        if CopyStr(C, 3, 1) in ['R', 'Q'] then
            Row.Pic.ImportStream(InS, 'before' + C)
        else
            if CopyStr(C, 1, 1) = 'P' then
                Row.Pics.ImportStream(InS, 'before' + C);
        Row.Insert();
    end;
}

codeunit 50112 "BHT Media Refused"
{
    TableNo = "BHT Md Row";

    trigger OnRun()
    var
        Res: Record "Media Resources";
        Tmp: Record "BHT Md Blob" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Tmp.Data.CreateOutStream(OutS);
        OutS.WriteText('media');
        Tmp.Insert();
        Tmp.CalcFields(Data);
        Tmp.Data.CreateInStream(InS);
        Res."Media Reference".ImportStream(InS, 'outside');
        Error('the session fails on purpose');
    end;
}
