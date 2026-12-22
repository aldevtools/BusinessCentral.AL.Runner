codeunit 50910 "NXI Insert_Measured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_Measured()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Row."Entry No." := 1;
        Row.Serial := 42;
        Row.Name := 'A';
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50911 "NXI Delete_Measured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Delete_Measured()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Seed(1);
        Log.Reset('');
        Row.Get(1);
        Row.Name := 'B';
        Row.Delete(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50912 "NXI Insert_SubscriberWrite_T"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_SubscriberWrite_TableTrigger()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('subwrite');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50913 "NXI Insert_SubscriberCallsPr"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_SubscriberCallsProcDirectly()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('subdirect');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50914 "NXI Insert_FromSubscriber_Ne"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_FromSubscriber_Nested()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('subinsert');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50915 "NXI Insert_FromTableTrigger_"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_FromTableTrigger_Nested()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('nested');
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50916 "NXI Insert_FromOtherTableTri"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_FromOtherTableTrigger()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Starter."Entry No." := 1;
        Starter.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50917 "NXI Insert_TryFunction_Resul"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_TryFunction_ResultUsed()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Row."Entry No." := 1;
        Row.Name := 'A';
        if Helper.TryInsert(Row) then;
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50918 "NXI Insert_ThreeExtensions"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_ThreeExtensions()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Three."Entry No." := 1;
        Three.Name := 'A';
        Three.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50919 "NXI Insert_AfterSetFilter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_AfterSetFilter()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Row.SetFilter(Serial, '40..50');
        Row."Entry No." := 1;
        Row.Serial := 42;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50920 "NXI Insert_AfterSetRange_Fil"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_AfterSetRange_FilterGroup2()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Row.FilterGroup(2);
        Row.SetRange(Serial, 40, 50);
        Row.FilterGroup(0);
        Row."Entry No." := 1;
        Row.Serial := 42;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50921 "NXI Insert_Descending"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_Descending()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Row.SetAscending("Entry No.", false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50922 "NXI Insert_AfterTransferFiel"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_AfterTransferFields()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Seed(5);
        Log.Reset('');
        Other.Get(5);
        Row.TransferFields(Other);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50923 "NXI Insert_AfterAssignFromOt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_AfterAssignFromOther()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Seed(5);
        Log.Reset('');
        Other.Get(5);
        Row := Other;
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50924 "NXI Delete_AfterSetLoadField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Delete_AfterSetLoadFields()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Seed(1);
        Log.Reset('');
        Row.SetLoadFields(Name);
        Row.Get(1);
        Row.Delete(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50925 "NXI Insert_ChangeCompanyOthe"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_ChangeCompanyOther()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Row.ChangeCompany('NXI Other Company');
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50926 "NXI Insert_RecordRef"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_RecordRef()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        RecRef.Open(Database::"NXI Row");
        RecRef.Field(1).Value := 1;
        RecRef.Insert(true);
        RecRef.Close();
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50927 "NXI Modify_ExtOnAfterModify"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Modify_ExtOnAfterModify()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Seed(1);
        Log.Reset('');
        Row.Get(1);
        Row.Name := 'M';
        Row.Modify(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50928 "NXI DeleteAll_True_Filtered"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure DeleteAll_True_Filtered()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Seed(1);
        Seed(2);
        Log.Reset('');
        Row.SetRange("Entry No.", 1, 2);
        Row.DeleteAll(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50929 "NXI DeleteAll_True_NoFilter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure DeleteAll_True_NoFilter()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Seed(1);
        Seed(2);
        Log.Reset('');
        Row.DeleteAll(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50930 "NXI Insert_False"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_False()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('');
        Row."Entry No." := 1;
        Row.Insert(false);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50931 "NXI Mark_XRecFieldWrite"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Mark_XRecFieldWrite()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('fieldwrite');
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50932 "NXI Mark_XRecSetRange"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Mark_XRecSetRange()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('setrange');
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50933 "NXI Mark_CopyFromXRec"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Mark_CopyFromXRec()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('copyfrom');
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50934 "NXI Mark_TableProcViewRead"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Mark_TableProcViewRead()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('procfilters');
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50935 "NXI Mark_XRecVarParam"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Mark_XRecVarParam()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('varparam');
        Row."Entry No." := 1;
        Row.Name := 'V';
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50936 "NXI Mark_FormatXRec"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Mark_FormatXRec()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('format');
        Row."Entry No." := 1;
        Row.Name := 'F';
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}

codeunit 50937 "NXI Mark_XRecFindFirst"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXI Log";

    local procedure Seed(EntryNo: Integer)
    var
        R: Record "NXI Row";
    begin
        R."Entry No." := EntryNo;
        R.Serial := 7;
        R.Name := 'OLD';
        R.Insert(false);
    end;

    [Test]
    procedure Mark_XRecFindFirst()
    var
        Row: Record "NXI Row";
        Other: Record "NXI Row";
        Three: Record "NXI Three";
        Starter: Record "NXI Starter";
        Helper: Codeunit "NXI Helper";
        RecRef: RecordRef;
    begin
        Log.Reset('');
        Log.Reset('findfirst');
        Row."Entry No." := 1;
        Row.Insert(true);
        if Log.Get() = '' then
            Log.Add('none');
    end;
}
