// Settings of a region's culture beside its formats (corpus pull request 2908, RcFormats_Info_*, RcFormats_List_*), in OnPreReport of
// a static Run, where the merged corpus pins the culture's name.
dotnet
{
    assembly("mscorlib")
    {
        type("System.Globalization.TextInfo"; NbRcTextInfo) { }
        type("System.Globalization.RegionInfo"; NbRcRegionInfo) { }
    }
}

report 77337 "Nb Rc Settings"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'de-DE';

    trigger OnPreReport()
    begin
        S.Read();
    end;

    var
        S: Codeunit "Nb Rc Settings Code";
}

codeunit 77338 "Nb Rc Settings Code"
{
    SingleInstance = true;

    var
        What: Text;
        Result: Text;

    procedure Ask(NewWhat: Text): Text
    begin
        What := NewWhat;
        Report.Run(Report::"Nb Rc Settings", false);
        exit(Result);
    end;

    procedure Read()
    var
        Ci: DotNet NbRcCi;
        Region: DotNet NbRcRegionInfo;
        Str: DotNet NbRcStr;
    begin
        case What of
            'list':
                Result := Ci.CurrentCulture.TextInfo.ListSeparator;
            'parent':
                Result := Ci.CurrentCulture.Parent.Name;
            'region':
                Result := Region.CurrentRegion.Name + ' ' + Region.CurrentRegion.CurrencySymbol;
            'upper':
                begin
                    Str := 'abc';
                    Result := Str.ToUpper();
                end;
            'write':
                begin
                    if Write() then;
                    Result := GetLastErrorText();
                end;
        end;
    end;

    [TryFunction]
    local procedure Write()
    var
        Ci: DotNet NbRcCi;
        TextInfo: DotNet NbRcTextInfo;
    begin
        TextInfo := Ci.CurrentCulture.TextInfo;
        TextInfo.ListSeparator := '#';
    end;
}

codeunit 77339 "Nb Rc Settings Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        F: Codeunit "Nb Rc Facts";
        S: Codeunit "Nb Rc Settings Code";

    [Test]
    procedure Settings_ListSeparator()
    begin
        F.Want(S.Ask('list'), ';');
    end;

    [Test]
    procedure Settings_Parent()
    begin
        F.Want(S.Ask('parent'), 'de');
    end;

    [Test]
    procedure Settings_CurrentRegion()
    begin
        F.Want(S.Ask('region'), 'US $');
    end;

    [Test]
    procedure Settings_ToUpper()
    begin
        F.Want(S.Ask('upper'), 'ABC');
    end;

    [Test]
    procedure Settings_WriteListSeparator()
    begin
        F.Want(S.Ask('write'), 'A call to System.Globalization.TextInfo.ListSeparator failed with this message: Instance is read-only.');
        F.Want(S.Ask('list'), ';');
    end;
}
