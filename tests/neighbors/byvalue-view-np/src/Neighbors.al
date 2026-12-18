// Neighbors of al-runner issues 10125 and 8814: a by-value Record copy under ReadIsolation ReadCommitted (`by-value-read-committed-view`),
// the row of a FindFirst and one Next handed on from an OnValidate (`by-value-next-after-find-first`), and the names `timestamp` that
// GetFilters and CurrentKey print for SystemRowVersion (`row-version-filter-timestamp`, `row-version-current-key-timestamp`).
// Each shape is a test codeunit of its own, so a refusal does not reach the next one.
table 50000 "NB BV Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; Amount; Decimal)
        {
            trigger OnValidate()
            begin
                case Mode of
                    1:
                        Trace := CopyStr(TableDescribe(Rec), 1, MaxStrLen(Trace));
                    2:
                        Trace := CopyStr(Rec.TableDescribe(Rec), 1, MaxStrLen(Trace));
                    3:
                        Trace := CopyStr(TableDescribe(xRec), 1, MaxStrLen(Trace));
                end;
            end;
        }
        field(5; Mode; Integer) { }
        field(6; Trace; Text[250]) { }
        field(7; Total; Integer) { FieldClass = FlowField; CalcFormula = count("NB BV Row"); }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnModify()
    begin
        if Mode = 4 then
            Trace := CopyStr(TableDescribe(Rec), 1, MaxStrLen(Trace));
    end;

    procedure TableDescribe(R: Record "NB BV Row"): Text
    begin
        exit('f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;
}

codeunit 50001 "NB BV Callee"
{
    procedure Describe(R: Record "NB BV Row"): Text
    begin
        exit('f={' + R.GetFilters() + '} n=' + Format(R.Count()));
    end;

    procedure Isolation(R: Record "NB BV Row"): Text
    begin
        exit(Format(R.ReadIsolation()));
    end;

    procedure Hop(R: Record "NB BV Row"): Text
    begin
        exit(Describe(R));
    end;

    procedure ViaTable(R: Record "NB BV Row"): Text
    begin
        exit(R.TableDescribe(R));
    end;
}

codeunit 50002 "NB BV Job"
{
    TableNo = "NB BV Row";

    trigger OnRun()
    begin
        Process(Rec, Log, 0);
    end;

    var
        Log: Text;

    procedure Process(var Row: Record "NB BV Row"; var Result: Text; What: Integer)
    begin
        if Row.FindSet() then
            repeat
                Result += '[' + Entry(Row, What) + ']';
            until Row.Next() = 0;
    end;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;

    local procedure Entry(Row: Record "NB BV Row"; What: Integer): Text
    var
        Callee: Codeunit "NB BV Callee";
    begin
        case What of
            1:
                exit(Callee.Isolation(Row));
            2:
                exit(Callee.Hop(Row));
            3:
                exit(Callee.ViaTable(Row));
        end;
        exit(Callee.Describe(Row));
    end;
}

codeunit 50003 "NB BV Support"
{
    procedure Seed()
    var
        Row: Record "NB BV Row";
        Index: Integer;
    begin
        Row.Reset();
        Row.DeleteAll();
        for Index := 1 to 4 do begin
            Row.Init();
            Row.Id := Index;
            Row.Name := CopyStr('N' + Format(6 - Index), 1, MaxStrLen(Row.Name));
            Row.Status := Index mod 2;
            Row.Amount := Index * 10;
            Row.Insert();
        end;
    end;

    procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}

codeunit 50010 "NB BV T50010"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_Group0Filter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50011 "NB BV T50011"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_AdHocKeyOtherField()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.SetCurrentKey(Amount);
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50012 "NB BV T50012"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_DeclaredKey_SecondHop()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.SetCurrentKey(Name);
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 2);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50013 "NB BV T50013"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_NoFilter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50014 "NB BV T50014"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadUncommitted_Group0Filter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadUncommitted);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50015 "NB BV T50015"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_RepeatableRead_Group0Filter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::RepeatableRead);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50016 "NB BV T50016"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_UpdLock_Group0Filter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50017 "NB BV T50017"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_Group2Filter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.FilterGroup(2);
        Row.SetFilter(Id, '>=1');
        Row.FilterGroup(0);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50018 "NB BV T50018"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_Group1Filter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.FilterGroup(1);
        Row.SetFilter(Id, '>=1');
        Row.FilterGroup(0);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50019 "NB BV T50019"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_AutoCalc()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Row.SetAutoCalcFields(Total);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50020 "NB BV T50020"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_LoadFields()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Row.SetLoadFields(Name);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50021 "NB BV T50021"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_Marks()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.SetFilter(Id, '>=1');
        Row.FindFirst();
        Row.Mark(true);
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50022 "NB BV T50022"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_MarkedOnly()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.SetFilter(Id, '>=1');
        Row.FindSet();
        repeat
            Row.Mark(true);
        until Row.Next() = 0;
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.MarkedOnly(true);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50023 "NB BV T50023"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_Descending()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Row.SetCurrentKey(Name);
        Row.SetAscending(Name, false);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50024 "NB BV T50024"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_DescendingOrder()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Row.Ascending(false);
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50025 "NB BV T50025"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_GetterOnCopy()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 1);
        Support.Check(Result, '[ReadCommitted][ReadCommitted][ReadCommitted][ReadCommitted]');
    end;
}

codeunit 50026 "NB BV T50026"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_GetterOnCopyNoFilter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Job.Process(Row, Result, 1);
        Support.Check(Result, '[ReadCommitted][ReadCommitted][ReadCommitted][ReadCommitted]');
    end;
}

codeunit 50027 "NB BV T50027"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_TableProcedure()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 3);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50028 "NB BV T50028"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_Default_Group0Filter()
    var
        Row: Record "NB BV Row";
        Job: Codeunit "NB BV Job";
        Support: Codeunit "NB BV Support";
        Result: Text;
    begin
        Support.Seed();
        Row.SetFilter(Id, '>=1');
        Job.Process(Row, Result, 0);
        Support.Check(Result, '[f={} n=4][f={} n=4][f={} n=4][f={} n=4]');
    end;
}

codeunit 50029 "NB BV T50029"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_FromTableCode()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Support.Check(Row.TableDescribe(Row), 'f={} n=4');
    end;
}

codeunit 50030 "NB BV T50030"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RC_ReadCommitted_ReadIsolationAfterReset()
    var
        Row: Record "NB BV Row";
        Callee: Codeunit "NB BV Callee";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Row.SetFilter(Id, '>=1');
        Row.Reset();
        Support.Check(Callee.Describe(Row), 'f={} n=4');
        Support.Check(Format(Row.ReadIsolation()), 'Default');
    end;
}

codeunit 50031 "NB BV T50031"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNext_Proc()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50032 "NB BV T50032"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNext_RecProc()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 2;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50033 "NB BV T50033"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNext_ThreeFilters()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.SetFilter(Name, '<>%1', 'N1');
        Row.SetRange(Status, Row.Status::Open, Row.Status::Posted);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50034 "NB BV T50034"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNext_TwoFilters()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.SetFilter(Name, '<>%1', 'N1');
        Row.FindFirst();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50035 "NB BV T50035"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNext_NoFilter()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.FindFirst();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50036 "NB BV T50036"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstOnly()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50037 "NB BV T50037"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_GetThenNext()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.Get(1);
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50038 "NB BV T50038"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextNext()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50039 "NB BV T50039"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextXRec()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 3;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50040 "NB BV T50040"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextThenSetRange()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        Row.SetRange(Id, 1, 4);
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50041 "NB BV T50041"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextGroup2Filter()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.FilterGroup(2);
        Row.SetRange(Id, 1, 4);
        Row.FilterGroup(0);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50042 "NB BV T50042"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextSecondaryKey()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.SetCurrentKey(Name);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50043 "NB BV T50043"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextOnModify()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 4;
        Row.Modify(true);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50044 "NB BV T50044"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextFails()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1);
        Row.FindFirst();
        Row.Next();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50045 "NB BV T50045"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstGetFiltersThenValidate()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        if Row.GetFilters() = '' then Error('no filters');
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50046 "NB BV T50046"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextGetFiltersThenValidate()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        if Row.GetFilters() = '' then Error('no filters');
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50047 "NB BV T50047"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextCountThenValidate()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        if Row.Count() <> 4 then Error('count');
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50048 "NB BV T50048"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Next_FindFirstNextFindThenValidate()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(Id, 1, 4);
        Row.FindFirst();
        Row.Next();
        Row.FindFirst();
        Row.Mode := 1;
        Row.Validate(Amount, 100);
        Support.Check(Row.Trace, 'f={} n=4');
    end;
}

codeunit 50049 "NB BV T50049"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_GetFilters_OneFilter()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(SystemRowVersion, 0, 9223372036854775807L);
        Support.Check(Row.GetFilters(), 'timestamp: 0..9223372036854775807');
    end;
}

codeunit 50050 "NB BV T50050"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_CurrentKey_OneField()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetCurrentKey(SystemRowVersion);
        Support.Check(Row.CurrentKey(), 'timestamp');
    end;
}

codeunit 50051 "NB BV T50051"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_GetFilters_TwoFilters()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(SystemRowVersion, 0, 9223372036854775807L);
        Row.SetRange(Id, 1, 4);
        if StrPos(Row.GetFilters(), 'SystemRowVersion: ') = 0 then
            Error('[%1]', Row.GetFilters());
    end;
}

codeunit 50052 "NB BV T50052"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_GetFilters_Group2()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.FilterGroup(2);
        Row.SetRange(SystemRowVersion, 0, 9223372036854775807L);
        if StrPos(Row.GetFilters(), 'SystemRowVersion: ') = 0 then
            Error('[%1]', Row.GetFilters());
    end;
}

codeunit 50053 "NB BV T50053"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_GetFilters_RecordRef()
    var
        Row: Record "NB BV Row";
        Ref: RecordRef;
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetRange(SystemRowVersion, 0, 9223372036854775807L);
        Ref.GetTable(Row);
        if StrPos(Ref.GetFilters(), 'SystemRowVersion: ') = 0 then
            Error('[%1]', Ref.GetFilters());
    end;
}

codeunit 50054 "NB BV T50054"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_CurrentKey_TwoFields()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetCurrentKey(SystemRowVersion, Id);
        if StrPos(Row.CurrentKey(), 'SystemRowVersion') = 0 then
            Error('[%1]', Row.CurrentKey());
    end;
}

codeunit 50055 "NB BV T50055"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_CurrentKey_RecordRef()
    var
        Row: Record "NB BV Row";
        Ref: RecordRef;
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Row.SetCurrentKey(SystemRowVersion);
        Ref.GetTable(Row);
        if StrPos(Ref.CurrentKey(), 'SystemRowVersion') = 0 then
            Error('[%1]', Ref.CurrentKey());
    end;
}

codeunit 50056 "NB BV T50056"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RV_CurrentKey_Default()
    var
        Row: Record "NB BV Row";
        Support: Codeunit "NB BV Support";
    begin
        Support.Seed();
        Support.Check(Row.CurrentKey(), 'Id');
    end;
}
