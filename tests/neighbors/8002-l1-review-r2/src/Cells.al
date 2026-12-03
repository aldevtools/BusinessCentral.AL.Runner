// Review round 2 of the L1 shape (al-runner issue 8002): three Next on a company sequence in test a, under al-runner's
// own runner with TestIsolation = Function. Corpus PR 1841 (SqNextThree.al T1, T4, T5, T6) measures test a with no
// commit of any kind, no failed run and no table write. Each codeunit adds one fact to test a that review round 1
// did not reach: a Codeunit.Run, a report, an XMLport import, a TestPage operation (each one commits under
// TransactionModel::None, none is measured in test a) and a CRM table write, before or after the Nexts.
// Test b asserts the probe's reading if it were served (Current 3, Next 4); no cell measures these shapes, so test b
// keeps main's refusal at the read.
table 91700 "LR2 Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 91701 "LR2 Crm"
{
    TableType = CRM;
    ExternalName = 'lr2_entity';
    fields
    {
        field(1; EntityId; Guid) { ExternalName = 'lr2_entityid'; ExternalType = 'Uniqueidentifier'; ExternalAccess = Insert; }
        field(2; Name; Text[100]) { ExternalName = 'lr2_name'; ExternalType = 'String'; }
    }
    keys
    {
        key(PK; EntityId) { Clustered = true; }
    }
}

page 91702 "LR2 Card"
{
    PageType = Card;
    SourceTable = "LR2 Row";
    layout
    {
        area(Content)
        {
            field(Code; Rec."Code") { ApplicationArea = All; }
        }
    }
}

report 91703 "LR2 Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "LR2 Row") { }
    }
}

xmlport 91704 "LR2 Import"
{
    Direction = Import;
    Format = Xml;
    schema
    {
        textelement(Root)
        {
            textelement(Item) { }
        }
    }
}

codeunit 91700 "LR2 Calls"
{
    procedure Nexts(Name: Text; Count: Integer)
    var
        i: Integer;
    begin
        for i := 1 to Count do
            if NumberSequence.Next(Name) = 0 then;
    end;

    procedure ReadsThree(Name: Text)
    begin
        Expect(NumberSequence.Current(Name), 3, 'current');
        Expect(NumberSequence.Next(Name), 4, 'next');
    end;

    local procedure Expect(Actual: BigInteger; Expected: BigInteger; What: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    procedure GuardedImport()
    var
        Row: Record "LR2 Row";
        Out: OutStream;
        Inp: InStream;
    begin
        Row.Data.CreateOutStream(Out);
        Out.WriteText('<Root><Item>x</Item></Root>');
        Row.Data.CreateInStream(Inp);
        if not Xmlport.Import(Xmlport::"LR2 Import", Inp) then
            Error('the import was expected to succeed');
    end;

    procedure OpenClose()
    var
        Card: TestPage "LR2 Card";
    begin
        Card.OpenView();
        Card.Close();
    end;

    procedure TempRefCall()
    var
        Buffer: Record "LR2 Row" temporary;
        Ref: RecordRef;
    begin
        Ref.GetTable(Buffer);
        if Ref.IsEmpty() then;
    end;

    procedure CrmInsert()
    var
        Entity: Record "LR2 Crm";
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'LR2', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'LR2');
        Entity.Name := 'x';
        Entity.Insert();
    end;
}

codeunit 91701 "LR2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'LR200|LR201|LR202|LR203|LR204|LR205|LR206|LR207|LR208|LR209|LR210|LR211|LR212|LR213|LR214|LR215|LR216'.Split('|') do
            if not NumberSequence.Exists(Name) then
                NumberSequence.Insert(Name, 1, 1);
    end;
}

codeunit 91702 "LR2 Empty Run"
{
    trigger OnRun()
    begin
    end;
}

// NoneRunBefore (TransactionModel::None): before the three Next calls.
codeunit 91710 "LR2 NoneRunBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Codeunit.Run(Codeunit::"LR2 Empty Run");
        Calls.Nexts('LR200', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR200');
    end;
}

// NoneRunAfter (TransactionModel::None): after the three Next calls.
codeunit 91711 "LR2 NoneRunAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Calls.Nexts('LR201', 3);
        Codeunit.Run(Codeunit::"LR2 Empty Run");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR201');
    end;
}

// RunBefore: before the three Next calls.
codeunit 91712 "LR2 RunBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Codeunit.Run(Codeunit::"LR2 Empty Run");
        Calls.Nexts('LR202', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR202');
    end;
}

// RunAfter: after the three Next calls.
codeunit 91713 "LR2 RunAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LR203', 3);
        Codeunit.Run(Codeunit::"LR2 Empty Run");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR203');
    end;
}

// ReportBefore: before the three Next calls.
codeunit 91714 "LR2 ReportBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Report.Run(Report::"LR2 Report", false);
        Calls.Nexts('LR204', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR204');
    end;
}

// ReportAfter: after the three Next calls.
codeunit 91715 "LR2 ReportAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LR205', 3);
        Report.Run(Report::"LR2 Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR205');
    end;
}

// NoneReportBefore (TransactionModel::None): before the three Next calls.
codeunit 91716 "LR2 NoneReportBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Report.Run(Report::"LR2 Report", false);
        Calls.Nexts('LR206', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR206');
    end;
}

// NoneReportAfter (TransactionModel::None): after the three Next calls.
codeunit 91717 "LR2 NoneReportAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Calls.Nexts('LR207', 3);
        Report.Run(Report::"LR2 Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR207');
    end;
}

// XmlPortBefore: before the three Next calls.
codeunit 91718 "LR2 XmlPortBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.GuardedImport();
        Calls.Nexts('LR208', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR208');
    end;
}

// XmlPortAfter: after the three Next calls.
codeunit 91719 "LR2 XmlPortAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LR209', 3);
        Calls.GuardedImport();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR209');
    end;
}

// NoneXmlPortBefore (TransactionModel::None): before the three Next calls.
codeunit 91720 "LR2 NoneXmlPortBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Calls.GuardedImport();
        Calls.Nexts('LR210', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR210');
    end;
}

// NoneTestPageBefore (TransactionModel::None): before the three Next calls.
codeunit 91721 "LR2 NoneTestPageBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Calls.OpenClose();
        Calls.Nexts('LR211', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR211');
    end;
}

// NoneTestPageAfter (TransactionModel::None): after the three Next calls.
codeunit 91722 "LR2 NoneTestPageAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Calls.Nexts('LR212', 3);
        Calls.OpenClose();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR212');
    end;
}

// TestPageBefore: before the three Next calls.
codeunit 91723 "LR2 TestPageBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.OpenClose();
        Calls.Nexts('LR213', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR213');
    end;
}

// CrmInsertBefore: before the three Next calls.
codeunit 91724 "LR2 CrmInsertBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.CrmInsert();
        Calls.Nexts('LR214', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR214');
    end;
}

// CrmInsertAfter: after the three Next calls.
codeunit 91725 "LR2 CrmInsertAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LR215', 3);
        Calls.CrmInsert();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR215');
    end;
}

// TempRefBefore: a RecordRef call on a temporary table before the three Next calls.
codeunit 91726 "LR2 TempRefBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR2 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.TempRefCall();
        Calls.Nexts('LR216', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR216');
    end;
}
