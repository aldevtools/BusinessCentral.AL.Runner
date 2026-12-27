// Reads of Tenant Media next to the icon row of a JPEG app logo (assumption app-logo-jpeg-sizes): a count of the row
// marks nothing, every read that returns it or depends on its assumed columns still marks.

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

    // The 8 x 8 JFIF logo of the corpus fixture app E, imported as Guided Experience imports an app's logo.
    local procedure ImportIcon(): Guid
    var
        Row: Record "PA Icon Row";
        Base64Convert: Codeunit "Base64 Convert";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
    begin
        Row.DeleteAll();
        TempBlob.CreateOutStream(OutStr);
        Base64Convert.FromBase64('/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAMCAgMCAgMDAwMEAwMEBQgFBQQEBQoHBwYIDAoMDAsKCwsNDhIQDQ4RDgsLEBYQERMUFRUVDA8XGBYUGBIUFRT/2wBDAQMEBAUEBQkFBQkUDQsNFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBT/wAARCAAIAAgDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAT/xAAYEAEAAwEAAAAAAAAAAAAAAAAAARdTof/EABUBAQEAAAAAAAAAAAAAAAAAAAYH/8QAGhEAAgIDAAAAAAAAAAAAAAAAAAUWUlOR8P/aAAwDAQACEQMRAD8AmquceAJPMXGXtiqOr6H/2Q==', OutStr);
        TempBlob.CreateInStream(InStr);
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
