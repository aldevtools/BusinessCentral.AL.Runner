// Permission sets that grant whole object types, read through Metadata Permission, Expanded Permission and Permission (al-runner
// issue 8032). The tests of "NW Refused Tests" have no
// measured answer: they stay "not run" on both sides.
table 98900 "NW Row"
{
    DataClassification = SystemMetadata;

    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 98900 "NW Table" { Assignable = true; Permissions = table * = X; }
permissionset 98901 "NW Data" { Assignable = true; Permissions = tabledata * = RIMD; }
permissionset 98902 "NW Cu" { Assignable = true; Permissions = codeunit * = X; }
permissionset 98903 "NW All" { Assignable = true; Permissions = codeunit * = X, page * = X, table * = X, tabledata * = RIMD, report * = X, query * = X, xmlport * = X, system * = X; }
permissionset 98904 "NW Ind" { Assignable = true; Permissions = tabledata * = rimd; }
permissionset 98905 "NW Mix Data" { Assignable = true; Permissions = tabledata * = RIMD, tabledata "NW Row" = R; }
permissionset 98906 "NW Mix Data IM" { Assignable = true; Permissions = tabledata * = RIMD, tabledata "NW Row" = IM; }
permissionset 98907 "NW Mix Table" { Assignable = true; Permissions = table * = X, tabledata "NW Row" = R, table "NW Row" = X; }
permissionset 98908 "NW page" { Assignable = true; Permissions = page * = X; }
permissionset 98909 "NW report" { Assignable = true; Permissions = report * = X; }
permissionset 98910 "NW query" { Assignable = true; Permissions = query * = X; }
permissionset 98911 "NW xmlport" { Assignable = true; Permissions = xmlport * = X; }
permissionset 98912 "NW system" { Assignable = true; Permissions = system * = X; }
permissionset 98913 "NW Mix Cu" { Assignable = true; Permissions = codeunit * = X, codeunit "NW Tests" = x; }
permissionset 98914 "NW R" { Assignable = true; Permissions = tabledata * = R; }
permissionset 98915 "NW Rimd" { Assignable = true; Permissions = tabledata * = Rimd; }
permissionset 98916 "NW Ind X" { Assignable = true; Permissions = codeunit * = x; }
permissionset 98917 "NW Mix Ind" { Assignable = true; Permissions = tabledata * = rimd, tabledata "NW Row" = R; }
permissionset 98918 "NW Mix Data Ind" { Assignable = true; Permissions = tabledata * = RIMD, tabledata "NW Row" = r; }
permissionset 98919 "NW Not Assignable" { Assignable = false; Permissions = table * = X; }
permissionset 98920 "NW Undeclared" {  Permissions = table * = X; }
permissionset 98921 "NW Plain" { Assignable = true; Permissions = tabledata "NW Row" = R; }
permissionset 98922 "NW Inc Plain" { Assignable = true; IncludedPermissionSets = "NW Plain"; Permissions = table * = X; }
permissionset 98923 "NW Inc Whole" { Assignable = true; IncludedPermissionSets = "NW Table"; }
permissionset 98924 "NW Exc" { Assignable = true; ExcludedPermissionSets = "NW Plain"; Permissions = table * = X; }
permissionset 98925 "NW Extended" { Assignable = true; Permissions = table * = X; }
permissionsetextension 98900 "NW Ext" extends "NW Extended" { Permissions = codeunit "NW Tests" = X; }

codeunit 98900 "NW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Rows: Codeunit "NW Rows";

    [Test]
    procedure Table_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW TABLE'), '1:0:----X;');
    end;

    [Test]
    procedure Table_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW TABLE'), '1:0:----X;');
    end;

    [Test]
    procedure Table_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW TABLE'), '1:0:----X;');
    end;

    [Test]
    procedure TableData_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW DATA'), '0:0:RIMD-;');
    end;

    [Test]
    procedure TableData_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW DATA'), '0:0:RIMD-;');
    end;

    [Test]
    procedure TableData_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW DATA'), '0:0:RIMD-;');
    end;

    [Test]
    procedure Codeunit_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW CU'), '5:0:----X;');
    end;

    [Test]
    procedure Codeunit_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW CU'), '5:0:----X;');
    end;

    [Test]
    procedure Codeunit_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW CU'), '5:0:----X;');
    end;

    [Test]
    procedure AllTypes_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW ALL'), '0:0:RIMD-;1:0:----X;3:0:----X;5:0:----X;6:0:----X;8:0:----X;9:0:----X;10:0:----X;');
    end;

    [Test]
    procedure AllTypes_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW ALL'), '0:0:RIMD-;1:0:----X;3:0:----X;5:0:----X;6:0:----X;8:0:----X;9:0:----X;10:0:----X;');
    end;

    [Test]
    procedure AllTypes_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW ALL'), '0:0:RIMD-;1:0:----X;3:0:----X;5:0:----X;6:0:----X;8:0:----X;9:0:----X;10:0:----X;');
    end;

    [Test]
    procedure Indirect_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW IND'), '0:0:rimd-;');
    end;

    [Test]
    procedure Indirect_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW IND'), '0:0:rimd-;');
    end;

    [Test]
    procedure Indirect_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW IND'), '0:0:rimd-;');
    end;

    [Test]
    procedure NamedRBesideRIMD_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW MIX DATA'), '0:0:RIMD-;0:98900:R----;');
    end;

    [Test]
    procedure NamedRBesideRIMD_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW MIX DATA'), '0:0:RIMD-;0:98900:RIMD-;');
    end;

    [Test]
    procedure NamedRBesideRIMD_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW MIX DATA'), '0:0:RIMD-;0:98900:RIMD-;');
    end;

    [Test]
    procedure NamedIMBesideRIMD_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW MIX DATA IM'), '0:0:RIMD-;0:98900:-IM--;');
    end;

    [Test]
    procedure NamedIMBesideRIMD_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW MIX DATA IM'), '0:0:RIMD-;0:98900:RIMD-;');
    end;

    [Test]
    procedure NamedIMBesideRIMD_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW MIX DATA IM'), '0:0:RIMD-;0:98900:RIMD-;');
    end;

    [Test]
    procedure OtherTypeBesideTable_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW MIX TABLE'), '0:98900:R----;1:0:----X;1:98900:----X;');
    end;

    [Test]
    procedure OtherTypeBesideTable_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW MIX TABLE'), '0:98900:R----;1:0:----X;1:98900:----X;');
    end;

    [Test]
    procedure OtherTypeBesideTable_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW MIX TABLE'), '0:98900:R----;1:0:----X;1:98900:----X;');
    end;

    [Test]
    procedure PageAlone_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW PAGE'), '8:0:----X;');
    end;

    [Test]
    procedure PageAlone_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW PAGE'), '8:0:----X;');
    end;

    [Test]
    procedure ReportAlone_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW REPORT'), '3:0:----X;');
    end;

    [Test]
    procedure ReportAlone_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW REPORT'), '3:0:----X;');
    end;

    [Test]
    procedure ReportAlone_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW REPORT'), '3:0:----X;');
    end;

    [Test]
    procedure QueryAlone_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW QUERY'), '9:0:----X;');
    end;

    [Test]
    procedure QueryAlone_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW QUERY'), '9:0:----X;');
    end;

    [Test]
    procedure QueryAlone_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW QUERY'), '9:0:----X;');
    end;

    [Test]
    procedure XmlportAlone_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW XMLPORT'), '6:0:----X;');
    end;

    [Test]
    procedure XmlportAlone_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW XMLPORT'), '6:0:----X;');
    end;

    [Test]
    procedure XmlportAlone_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW XMLPORT'), '6:0:----X;');
    end;

    [Test]
    procedure SystemAlone_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW SYSTEM'), '10:0:----X;');
    end;

    [Test]
    procedure SystemAlone_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW SYSTEM'), '10:0:----X;');
    end;

    [Test]
    procedure SystemAlone_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW SYSTEM'), '10:0:----X;');
    end;

    [Test]
    procedure IndirectBesideDirect_Count_Metadata()
    var
        Row: Record "Metadata Permission";
    begin
        Row.SetRange("Role ID", 'NW MIX CU');
        Rows.Expect(Format(Row.Count()), '2');
    end;

    [Test]
    procedure IndirectBesideDirect_Count_Expanded()
    var
        Row: Record "Expanded Permission";
    begin
        Row.SetRange("Role ID", 'NW MIX CU');
        Rows.Expect(Format(Row.Count()), '2');
    end;

    [Test]
    procedure IndirectBesideDirect_Count_Permission()
    var
        Row: Record "Permission";
    begin
        Row.SetRange("Role ID", 'NW MIX CU');
        Rows.Expect(Format(Row.Count()), '2');
    end;

    [Test]
    procedure IndirectBesideDirect_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW MIX CU'), '5:0:----X;5:98900:----x;');
    end;

    [Test]
    procedure GetByKey_ObjectIdZero()
    var
        Row: Record "Metadata Permission";
        Me: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Me);
        Row.Get(Me.Id, 'NW TABLE', Row."Object Type"::Table, 0);
        Rows.Expect(Format(Row."Execute Permission"), 'Yes');
    end;

    [Test]
    procedure GetByKey_ObjectOfTheTypeHasNoRow()
    var
        Row: Record "Metadata Permission";
        Me: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Me);
        Rows.Expect(Format(Row.Get(Me.Id, 'NW TABLE', Row."Object Type"::Table, 98900)), 'No');
    end;

    [Test]
    procedure ObjectName_ObjectIdZero()
    var
        Row: Record "Metadata Permission";
    begin
        Row.SetRange("Role ID", 'NW TABLE');
        Row.FindFirst();
        Row.CalcFields("Object Name");
        Rows.Expect(Row."Object Name", '');
    end;
}

codeunit 98901 "NW Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Rows: Codeunit "NW Rows";

    [Test]
    procedure IndirectBesideDirect_Level_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW MIX CU'), 'refused');
    end;

    [Test]
    procedure IndirectBesideDirect_Level_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW MIX CU'), 'refused');
    end;

    [Test]
    procedure MaskR_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW R'), 'refused');
    end;

    [Test]
    procedure MaskR_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW R'), 'refused');
    end;

    [Test]
    procedure MaskR_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW R'), 'refused');
    end;

    [Test]
    procedure MaskMixedCase_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW RIMD'), 'refused');
    end;

    [Test]
    procedure MaskMixedCase_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW RIMD'), 'refused');
    end;

    [Test]
    procedure MaskMixedCase_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW RIMD'), 'refused');
    end;

    [Test]
    procedure IndirectExecute_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW IND X'), 'refused');
    end;

    [Test]
    procedure IndirectExecute_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW IND X'), 'refused');
    end;

    [Test]
    procedure IndirectExecute_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW IND X'), 'refused');
    end;

    [Test]
    procedure NamedBesideIndirect_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW MIX IND'), 'refused');
    end;

    [Test]
    procedure NamedBesideIndirect_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW MIX IND'), 'refused');
    end;

    [Test]
    procedure NamedBesideIndirect_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW MIX IND'), 'refused');
    end;

    [Test]
    procedure NamedIndirectBesideRIMD_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW MIX DATA IND'), 'refused');
    end;

    [Test]
    procedure NamedIndirectBesideRIMD_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW MIX DATA IND'), 'refused');
    end;

    [Test]
    procedure NamedIndirectBesideRIMD_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW MIX DATA IND'), 'refused');
    end;

    [Test]
    procedure NotAssignable_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW NOT ASSIGNABLE'), 'refused');
    end;

    [Test]
    procedure NotAssignable_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW NOT ASSIGNABLE'), 'refused');
    end;

    [Test]
    procedure AssignableUndeclared_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW UNDECLARED'), 'refused');
    end;

    [Test]
    procedure AssignableUndeclared_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW UNDECLARED'), 'refused');
    end;

    [Test]
    procedure IncludesPlainSet_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW INC PLAIN'), 'refused');
    end;

    [Test]
    procedure IncludesPlainSet_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW INC PLAIN'), 'refused');
    end;

    [Test]
    procedure IncludesPlainSet_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW INC PLAIN'), 'refused');
    end;

    [Test]
    procedure IncludedByAnother_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW INC WHOLE'), 'refused');
    end;

    [Test]
    procedure IncludedByAnother_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW INC WHOLE'), 'refused');
    end;

    [Test]
    procedure Excludes_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW EXC'), 'refused');
    end;

    [Test]
    procedure Excludes_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW EXC'), 'refused');
    end;

    [Test]
    procedure Excludes_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW EXC'), 'refused');
    end;

    [Test]
    procedure Extended_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW EXTENDED'), 'refused');
    end;

    [Test]
    procedure Extended_Expanded()
    begin
        Rows.Expect(Rows.ExpandedRows('NW EXTENDED'), 'refused');
    end;

    [Test]
    procedure Extended_Permission()
    begin
        Rows.Expect(Rows.PermissionRows('NW EXTENDED'), 'refused');
    end;

    [Test]
    procedure Unfiltered_Metadata()
    var
        Row: Record "Metadata Permission";
    begin
        Rows.Expect(Format(Row.IsEmpty()), 'No');
    end;
}

codeunit 98902 "NW Rows"
{
    procedure MetadataRows(RoleId: Code[30]) Result: Text
    var
        Row: Record "Metadata Permission";
    begin
        Row.SetRange("Role ID", RoleId);
        if Row.FindSet() then
            repeat
                Result += Format(Row."Object Type", 0, 2) + ':' + Format(Row."Object ID") + ':' + Letter(Row."Read Permission", 'R') + Letter(Row."Insert Permission", 'I') +
                    Letter(Row."Modify Permission", 'M') + Letter(Row."Delete Permission", 'D') + Letter(Row."Execute Permission", 'X') + ';';
            until Row.Next() = 0;
    end;

    procedure ExpandedRows(RoleId: Code[30]) Result: Text
    var
        Row: Record "Expanded Permission";
    begin
        Row.SetRange("Role ID", RoleId);
        if Row.FindSet() then
            repeat
                Result += Format(Row."Object Type", 0, 2) + ':' + Format(Row."Object ID") + ':' + Letter(Row."Read Permission", 'R') + Letter(Row."Insert Permission", 'I') +
                    Letter(Row."Modify Permission", 'M') + Letter(Row."Delete Permission", 'D') + Letter(Row."Execute Permission", 'X') + ';';
            until Row.Next() = 0;
    end;

    procedure PermissionRows(RoleId: Code[30]) Result: Text
    var
        Row: Record "Permission";
    begin
        Row.SetRange("Role ID", RoleId);
        if Row.FindSet() then
            repeat
                Result += Format(Row."Object Type", 0, 2) + ':' + Format(Row."Object ID") + ':' + Letter(Row."Read Permission", 'R') + Letter(Row."Insert Permission", 'I') +
                    Letter(Row."Modify Permission", 'M') + Letter(Row."Delete Permission", 'D') + Letter(Row."Execute Permission", 'X') + ';';
            until Row.Next() = 0;
    end;

    local procedure Letter(Value: Option " ",Yes,Indirect; Which: Text[1]): Text
    begin
        case Value of
            Value::Yes:
                exit(Which);
            Value::Indirect:
                exit(Which.ToLower());
        end;
        exit('-');
    end;

    procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;
}

// Main answers these: the results must stay.
codeunit 98903 "NW Main Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Rows: Codeunit "NW Rows";

    [Test]
    procedure PageAlone_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW PAGE'), '8:0:----X;');
    end;

    [Test]
    procedure PlainSet_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW PLAIN'), '0:98900:R----;');
    end;

    [Test]
    procedure SetWithNoWildcardThatIncludes_Metadata()
    begin
        Rows.Expect(Rows.MetadataRows('NW INC WHOLE'), '');
    end;
}
