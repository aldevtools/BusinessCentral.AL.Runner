// Reads of Tenant Media next to the icon row of a JPEG app logo (assumption app-logo-jpeg-sizes): a count of the row
// marks nothing, every read that returns it or depends on its assumed columns still marks.

table 78722 "PA Icon Bytes"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Content; Blob) { }
    }
}

table 78720 "PA Icon Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Icon; Media) { }
        field(3; Rows; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("Tenant Media");
        }
        field(4; Widths; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("Tenant Media".Width);
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 78721 "PA Icon Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure WriteHex(var OutStr: OutStream; Hex: Text)
    var
        Digits: Text;
        One: Byte;
        i: Integer;
    begin
        Digits := '0123456789ABCDEF';
        for i := 1 to StrLen(Hex) div 2 do begin
            One := 16 * (StrPos(Digits, CopyStr(Hex, 2 * i - 1, 1)) - 1) + StrPos(Digits, CopyStr(Hex, 2 * i, 1)) - 1;
            OutStr.Write(One);
        end;
    end;

    // The 8 x 8 JFIF logo of the corpus fixture app E, imported as Guided Experience imports an app's logo.
    local procedure ImportIcon(): Guid
    var
        Row: Record "PA Icon Row";
        Holder: Record "PA Icon Bytes" temporary;
        OutStr: OutStream;
        InStr: InStream;
    begin
        Row.DeleteAll();
        Holder.Content.CreateOutStream(OutStr);
        WriteHex(OutStr, 'FFD8FFE000104A46494600010100000100010000FFDB0043000302020302020303030304030304050805050404050A070706');
        WriteHex(OutStr, '080C0A0C0C0B0A0B0B0D0E12100D0E110E0B0B1016101113141515150C0F171816141812141514FFDB004301030404050405');
        WriteHex(OutStr, '09050509140D0B0D141414141414141414141414141414141414141414141414141414141414141414141414141414141414');
        WriteHex(OutStr, '1414141414141414FFC00011080008000803012200021101031101FFC4001500010100000000000000000000000000000004');
        WriteHex(OutStr, 'FFC40018100100030100000000000000000000000000011753A1FFC4001501010100000000000000000000000000000607FF');
        WriteHex(OutStr, 'C4001A1100020203000000000000000000000000000516525391F0FFDA000C03010002110311003F009AAB9C78024F317197');
        WriteHex(OutStr, 'B62A8EAFA1FFD9');
        Holder.Content.CreateInStream(InStr);
        Row.Id := 1;
        Row.Icon.ImportStream(InStr, CreateGuid());
        Row.Insert();
        exit(Row.Icon.MediaId);
    end;

    local procedure Same(Expected: Integer; Actual: Integer)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Count_And_IsEmpty_With_An_Icon_Row()
    var
        TenantMedia: Record "Tenant Media";
        Before: Integer;
    begin
        Before := TenantMedia.Count();
        ImportIcon();
        Same(Before + 1, TenantMedia.Count());
        if TenantMedia.IsEmpty() then
            Error('empty');
    end;

    [Test]
    procedure RecordRef_Count_With_An_Icon_Row()
    var
        Ref: RecordRef;
        Before: Integer;
    begin
        Ref.Open(Database::"Tenant Media");
        Before := Ref.Count();
        ImportIcon();
        Same(Before + 1, Ref.Count());
    end;

    [Test]
    procedure Count_By_The_Id_Of_The_Icon_Row()
    var
        TenantMedia: Record "Tenant Media";
        Id: Guid;
    begin
        Id := ImportIcon();
        TenantMedia.SetRange(ID, Id);
        Same(1, TenantMedia.Count());
    end;

    [Test]
    procedure Count_Filtered_On_Width()
    var
        TenantMedia: Record "Tenant Media";
        Id: Guid;
    begin
        Id := ImportIcon();
        TenantMedia.SetRange(ID, Id);
        TenantMedia.SetRange(Width, 8);
        Same(1, TenantMedia.Count());
    end;

    [Test]
    procedure Get_Of_The_Icon_Row()
    var
        TenantMedia: Record "Tenant Media";
    begin
        if not TenantMedia.Get(ImportIcon()) then
            Error('not found');
        Same(8, TenantMedia.Height);
    end;

    [Test]
    procedure FindSet_Over_The_Icon_Row()
    var
        TenantMedia: Record "Tenant Media";
        Id: Guid;
        Width: Integer;
    begin
        Id := ImportIcon();
        TenantMedia.SetRange(ID, Id);
        if TenantMedia.FindSet() then
            repeat
                Width += TenantMedia.Width;
            until TenantMedia.Next() = 0;
        Same(8, Width);
    end;

    [Test]
    procedure CalcSums_Of_The_Width()
    var
        TenantMedia: Record "Tenant Media";
        Id: Guid;
    begin
        Id := ImportIcon();
        TenantMedia.SetRange(ID, Id);
        TenantMedia.CalcSums(Width);
        Same(8, TenantMedia.Width);
    end;

    [Test]
    procedure FlowField_Count_With_An_Icon_Row()
    var
        Row: Record "PA Icon Row";
        TenantMedia: Record "Tenant Media";
    begin
        ImportIcon();
        Row.Get(1);
        Row.CalcFields(Rows);
        Same(TenantMedia.Count(), Row.Rows);
    end;

    [Test]
    procedure FlowField_Sum_Over_The_Icon_Row()
    var
        Row: Record "PA Icon Row";
    begin
        ImportIcon();
        Row.Get(1);
        Row.CalcFields(Widths);
        if Row.Widths < 8 then
            Error('sum %1', Row.Widths);
    end;
}
