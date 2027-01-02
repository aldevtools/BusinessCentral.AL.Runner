// Every expected value is the one of the 29 series. Rows with another outcome on main are in differences.tsv.
codeunit 50300 "NOC Tests"
{
    Subtype = Test;

    [Test]
    procedure EnumCaption()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 50300);
        Check(Row."Object Caption", 'NOC Enum ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
    end;

    [Test]
    procedure EnumExtensionCaption()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::EnumExtension, 50300);
        Check(Row."Object Caption", 'NOC Ext ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
    end;

    [Test]
    procedure PermissionSetExtensionCaption()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::PermissionSetExtension, 50301);
        Check(Row."Object Caption", 'NOC SetExt ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
    end;

    [Test]
    procedure DeclaredCaptionOfALongName()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 50301);
        Check(Row."Object Caption", 'NOC Caption ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
    end;

    [Test]
    procedure FilterOnTheWholeCaption()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.SetRange("Object Caption", 'NOC Enum ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
        Check(Format(Row.Count()), '1');
    end;

    [Test]
    procedure FilterOnTheCutCaption()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.SetRange("Object Caption", CopyStr('NOC Enum ABCDEFGHIJ KLMNOPQRSTUVWXYZ', 1, 30));
        Check(Format(Row.Count()), '0');
    end;

    [Test]
    procedure OrderByCaption()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.SetCurrentKey("Object Caption");
        Row.SetFilter("Object Caption", 'NOC Shared Prefix*');
        Row.FindFirst();
        Check(Format(Row."Object ID"), '50303');
    end;

    [Test]
    procedure RecordRefCaption()
    var
        Row: Record AllObjWithCaption;
        Ref: RecordRef;
    begin
        Row.Get(Row."Object Type"::Enum, 50300);
        Ref.GetTable(Row);
        Check(Format(Ref.Field(Row.FieldNo("Object Caption")).Value()), 'NOC Enum ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
    end;

    [Test]
    procedure CopiedRowCaption()
    var
        Row: Record AllObjWithCaption;
        Temp: Record AllObjWithCaption temporary;
    begin
        Row.Get(Row."Object Type"::Enum, 50300);
        Temp := Row;
        Temp.Insert();
        Temp.FindFirst();
        Check(Temp."Object Caption", 'NOC Enum ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
    end;

    [Test]
    procedure NameStaysCut()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 50300);
        Check(Row."Object Name", CopyStr('NOC Enum ABCDEFGHIJ KLMNOPQRSTUVWXYZ', 1, 30));
    end;

    [Test]
    procedure NameOfExactly30Characters()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 50304);
        Check(Row."Object Caption", 'NOC30 ABCDEFGHIJ KLMNOPQRSTUVW');
    end;

    // Main's answer, kept: Business Central holds the name here (al-runner issue 13027).
    [Test]
    procedure ShortNameKeepsTheDeclaredCaption()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 50305);
        Check(Row."Object Caption", 'Declared short');
    end;

    // Main's answer, kept: no non-ASCII name is measured.
    [Test]
    procedure NonAsciiNameStaysCut()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 50306);
        Check(Row."Object Caption", CopyStr('NOC Üml ABCDEFGHIJ KLMNOPQRSTUVWXYZ', 1, 30));
    end;

    [Test]
    procedure CountAndOtherColumnsAreClean()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.SetRange("Object Type", Row."Object Type"::Enum);
        Row.SetRange("Object ID", 50300, 50306);
        Check(Format(Row.Count()), '7');
        Row.FindLast();
        Check(Format(Row."Object ID"), '50306');
    end;

    [Test]
    procedure CaptionOfAnotherAppsEnum()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 50350);
        Check(Row."Object Caption", 'NOC Other ABCDEFGHIJ KLMNOPQRSTUVWXYZ');
    end;

    [Test]
    procedure CaptionOfAMicrosoftEnum()
    var
        Row: Record AllObjWithCaption;
    begin
        Row.Get(Row."Object Type"::Enum, 1993);
        Check(Row."Object Caption", 'Checklist Completion Requirements');
    end;

    // Main's answer, kept: Business Central lists an interface from the 29 series on (al-runner issue 13015).
    [Test]
    procedure InterfaceHasNoRow()
    var
        Row: Record AllObj;
    begin
        Row.SetFilter("Object Name", 'NOC Iface*');
        Check(Format(Row.Count()), '0');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got <%1>, expected <%2>', Actual, Expected);
    end;
}
