// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-find-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); the objects of KeyLookupFlowFieldPartialKey.al, test codeunit 71462
// Probe (al-runner 10555): the walks and the record methods under a lookup FlowField key while a filter leaves one value of
//   some, or of all, fields of a primary key of two or three fields; also where that filter leaves one row or no row.
//   A row stands as its primary key; '!' after it: the variable holds another lookup value than the source row has.
// BC versions: measured on a local BC 28.5 only.
codeunit 71462 "REC KPK Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "REC KPK Data";
        Observer: Codeunit "Probe Observer";
        ExpectedRows: Dictionary of [Text, Text];

    // The keys: T Text, C Code, I Integer, D Date, S DateTime, A Decimal, F Boolean, and two keys of two fields. The values:
    // the rows ascending, then with SetAscending(the lookup field, false), then each walk that gives other rows.
    local procedure Walks(PrimaryKeyFields: Integer; Filters: Text)
    var
        KeyName: Text;
    begin
        Clear(Observer);
        Clear(ExpectedRows);
        Data.Initialize();
        foreach KeyName in AllKeyNames().Split(',') do
            Observer.Observe(KeyName, Data.Walk(PrimaryKeyFields, KeyName, Filters));
    end;

    local procedure AllKeyNames(): Text
    begin
        exit('T,C,I,D,S,A,F,Doc+I,I+C');
    end;

    // The expected rows of some keys; with the last key they all go to the observer, in the order of the walks.
    local procedure Rows(KeyNames: Text; Expected: Text)
    var
        KeyName: Text;
    begin
        foreach KeyName in KeyNames.Split(',') do
            ExpectedRows.Add(KeyName, Expected);
        if ExpectedRows.Count() = AllKeyNames().Split(',').Count() then
            foreach KeyName in AllKeyNames().Split(',') do
                Observer.Expect(KeyName, ExpectedRows.Get(KeyName));
    end;

    local procedure AllKeys(PrimaryKeyFields: Integer; Filters: Text; Expected: Text)
    begin
        Walks(PrimaryKeyFields, Filters);
        Rows(AllKeyNames(), Expected);
        Observer.Verify();
    end;

    // The answers of the calls under the Code key and under the Integer key, each with the row it leaves.
    local procedure Calls(Filters: Text; CallNames: Text; CodeKey: Text; IntegerKey: Text)
    begin
        Clear(Observer);
        Observer.Observe('C', Data.Methods('C', Filters, CallNames));
        Observer.Observe('I', Data.Methods('I', Filters, CallNames));
        Observer.Expect('C', CodeKey);
        Observer.Expect('I', IntegerKey);
        Observer.Verify();
    end;

    // As Calls, with the lines of the table after them.
    local procedure Writes(Filters: Text; CallNames: Text; CodeKey: Text; CodeLines: Text; IntegerKey: Text; IntegerLines: Text)
    begin
        Clear(Observer);
        Observer.Observe('C', Data.Methods('C', Filters, CallNames));
        Observer.Observe('C lines', Data.Lines());
        Observer.Observe('I', Data.Methods('I', Filters, CallNames));
        Observer.Observe('I lines', Data.Lines());
        Observer.Expect('C', CodeKey);
        Observer.Expect('C lines', CodeLines);
        Observer.Expect('I', IntegerKey);
        Observer.Expect('I lines', IntegerLines);
        Observer.Verify();
    end;

    [Test]
    procedure Two_NoFilter()
    begin
        Walks(2, '');
        Rows('T,C,D,S', 'A20 A60 M10 A30 A50 B10 N10 A40 B30 A10 B20 C10 | A10 B20 C10 A40 B30 A30 A50 B10 N10 A20 A60 M10');
        Rows('I,A', 'A30 A50 B10 N10 A20 A60 M10 A40 B30 A10 B20 C10 | A10 B20 C10 A40 B30 A20 A60 M10 A30 A50 B10 N10');
        Rows('F', 'A20 A30 A50 A60 B10 M10 N10 A10 A40 B20 B30 C10 | A10 A40 B20 B30 C10 A20 A30 A50 A60 B10 M10 N10');
        Rows('Doc+I', 'A30 A50 A20 A60 A40 A10 B10 B30 B20 C10 M10 N10 | A10 A40 A20 A60 A30 A50 B20 B30 B10 C10 M10 N10');
        Rows('I+C', 'A30 A50 B10 N10 A20 A60 M10 A40 B30 A10 B20 C10 | A30 A50 B10 N10 A20 A60 M10 A40 B30 A10 B20 C10');
        Observer.Verify();
    end;

    [Test]
    procedure Two_Document()
    begin
        Walks(2, 'Doc=A');
        Rows('T,C,D,S', 'A20 A60 A30 A50 A40 A10 | A10 A40 A30 A50 A20 A60');
        Rows('I,A,Doc+I', 'A30 A50 A20 A60 A40 A10 | A10 A40 A20 A60 A30 A50');
        Rows('F', 'A20 A30 A50 A60 A10 A40 | A10 A40 A20 A30 A50 A60');
        Rows('I+C', 'A30 A50 A20 A60 A40 A10 | A30 A50 A20 A60 A40 A10');
        Observer.Verify();
    end;

    [Test]
    procedure Two_DocumentOneRow_Above()
    begin
        AllKeys(2, 'Doc=C', 'C10 | C10');
    end;

    [Test]
    procedure Two_DocumentOneRow_NoSource()
    begin
        AllKeys(2, 'Doc=M', 'M10 | M10');
    end;

    [Test]
    procedure Two_DocumentOneRow_Below()
    begin
        AllKeys(2, 'Doc=N', 'N10 | N10');
    end;

    [Test]
    procedure Two_DocumentNoRow()
    begin
        AllKeys(2, 'Doc=X', '- | -');
    end;

    [Test]
    procedure Two_DocumentTwice()
    begin
        Walks(2, 'Doc=B|B');
        Rows('T,C,I,D,S,A,Doc+I', 'B10 B30 B20 | B20 B30 B10');
        Rows('F', 'B10 B20 B30 | B20 B30 B10');
        Rows('I+C', 'B10 B30 B20 | B10 B30 B20');
        Observer.Verify();
    end;

    [Test]
    procedure Two_Line()
    begin
        Walks(2, 'Line=10');
        Rows('T,C,D,S', 'M10 B10 N10 A10 C10 | A10 C10 B10 N10 M10');
        Rows('I,A', 'B10 N10 M10 A10 C10 | A10 C10 M10 B10 N10');
        Rows('F', 'B10 M10 N10 A10 C10 | A10 C10 B10 M10 N10');
        Rows('Doc+I', 'A10 B10 C10 M10 N10 | A10 B10 C10 M10 N10');
        Rows('I+C', 'B10 N10 M10 A10 C10 | B10 N10 M10 A10 C10');
        Observer.Verify();
    end;

    [Test]
    procedure Two_LineOneRow()
    begin
        AllKeys(2, 'Line=50', 'A50 | A50');
    end;

    // One value of every primary key field: one key. The first of two finds leaves the lookups of the key blank.
    [Test]
    procedure Two_Both()
    begin
        Walks(2, 'Doc=A Line=30');
        Rows('T,C,D,S', 'A30! first[A30! A30] | desc A30! last[A30 A30!] | A30! last[A30 A30!]');
        Rows('I,A,Doc+I', 'A30! last[A30 A30!] | desc A30! first[A30! A30] | A30! first[A30! A30]');
        Rows('F', 'A30 | A30');
        Rows('I+C', 'A30! last[A30 A30!] | desc A30! first[A30! A30] | A30! last[A30 A30!]');
        Observer.Verify();
    end;

    [Test]
    procedure Two_DocumentRange()
    begin
        Walks(2, 'Doc=A..B');
        Rows('T,C,D,S', 'A20 A60 A30 A50 B10 A40 B30 A10 B20 | A10 B20 A40 B30 A30 A50 B10 A20 A60');
        Rows('I,A', 'A30 A50 B10 A20 A60 A40 B30 A10 B20 | A10 B20 A40 B30 A20 A60 A30 A50 B10');
        Rows('F', 'A20 A30 A50 A60 B10 A10 A40 B20 B30 | A10 A40 B20 B30 A20 A30 A50 A60 B10');
        Rows('Doc+I', 'A30 A50 A20 A60 A40 A10 B10 B30 B20 | A10 A40 A20 A60 A30 A50 B20 B30 B10');
        Rows('I+C', 'A30 A50 B10 A20 A60 A40 B30 A10 B20 | A30 A50 B10 A20 A60 A40 B30 A10 B20');
        Observer.Verify();
    end;

    [Test]
    procedure Two_Document_LineRange()
    begin
        Walks(2, 'Doc=A Line=20..50');
        Rows('T,C,D,S', 'A20 A30 A50 A40 | A40 A30 A50 A20');
        Rows('I,A,Doc+I', 'A30 A50 A20 A40 | A40 A20 A30 A50');
        Rows('F', 'A20 A30 A50 A40 | A40 A20 A30 A50');
        Rows('I+C', 'A30 A50 A20 A40 | A30 A50 A20 A40');
        Observer.Verify();
    end;

    [Test]
    procedure Two_Document_LineRangeOneRow()
    begin
        AllKeys(2, 'Doc=A Line=45..55', 'A50 | A50');
    end;

    [Test]
    procedure Two_Document_TwoLines()
    begin
        Walks(2, 'Doc=A Line=30|60');
        Rows('T,C,D,S', 'A60 A30 | A30 A60');
        Rows('I,A,Doc+I', 'A30 A60 | A60 A30');
        Rows('F,I+C', 'A30 A60 | A30 A60');
        Observer.Verify();
    end;

    [Test]
    procedure Two_Document_LookupFilter()
    begin
        Walks(2, 'Doc=A Integer=<>0');
        Rows('T,C,I,D,S,A,Doc+I', 'A30 A50 A40 A10 | A10 A40 A30 A50');
        Rows('F', 'A30 A50 A10 A40 | A10 A40 A30 A50');
        Rows('I+C', 'A30 A50 A40 A10 | A30 A50 A40 A10');
        Observer.Verify();
    end;

    [Test]
    procedure Two_Document_LookupFilterOneRow()
    begin
        AllKeys(2, 'Doc=A Integer=3', 'A40 | A40');
    end;

    [Test]
    procedure Two_UniqueKey()
    begin
        AllKeys(2, 'Unique=3', 'A30 | A30');
    end;

    // One value of the SystemId is one key too.
    [Test]
    procedure Two_SystemId()
    begin
        Walks(2, 'SystemId=30');
        Rows('T,C,D,S', 'A30! first[A30! A30] | desc A30! last[A30 A30!] | A30! last[A30 A30!]');
        Rows('I,A,Doc+I', 'A30! last[A30 A30!] | desc A30! first[A30! A30] | A30! first[A30! A30]');
        Rows('F', 'A30 | A30');
        Rows('I+C', 'A30! last[A30 A30!] | desc A30! first[A30! A30] | A30! last[A30 A30!]');
        Observer.Verify();
    end;

    [Test]
    procedure Three_FirstField()
    begin
        Walks(3, 'Kind=2');
        Rows('T,C,I,D,S,A,F,Doc+I', '2A10 2A30 | 2A30 2A10');
        Rows('I+C', '2A10 2A30 | 2A10 2A30');
        Observer.Verify();
    end;

    [Test]
    procedure Three_FirstTwo()
    begin
        Walks(3, 'Kind=1 Doc=A');
        Rows('T,C,D,S', '1A20 1A60 1A30 1A50 1A40 1A10 | 1A10 1A40 1A30 1A50 1A20 1A60');
        Rows('I,A,Doc+I', '1A30 1A50 1A20 1A60 1A40 1A10 | 1A10 1A40 1A20 1A60 1A30 1A50');
        Rows('F', '1A20 1A30 1A50 1A60 1A10 1A40 | 1A10 1A40 1A20 1A30 1A50 1A60');
        Rows('I+C', '1A30 1A50 1A20 1A60 1A40 1A10 | 1A30 1A50 1A20 1A60 1A40 1A10');
        Observer.Verify();
    end;

    [Test]
    procedure Three_FirstTwo_OneRow()
    begin
        AllKeys(3, 'Kind=1 Doc=N', '1N10 | 1N10');
    end;

    [Test]
    procedure Three_SecondField()
    begin
        AllKeys(3, 'Doc=N', '1N10 | 1N10');
    end;

    [Test]
    procedure Three_FirstAndThird()
    begin
        Walks(3, 'Kind=1 Line=10');
        Rows('T,C,D,S', '1M10 1B10 1N10 1A10 1C10 | 1A10 1C10 1B10 1N10 1M10');
        Rows('I,A', '1B10 1N10 1M10 1A10 1C10 | 1A10 1C10 1M10 1B10 1N10');
        Rows('F', '1B10 1M10 1N10 1A10 1C10 | 1A10 1C10 1B10 1M10 1N10');
        Rows('Doc+I', '1A10 1B10 1C10 1M10 1N10 | 1A10 1B10 1C10 1M10 1N10');
        Rows('I+C', '1B10 1N10 1M10 1A10 1C10 | 1B10 1N10 1M10 1A10 1C10');
        Observer.Verify();
    end;

    [Test]
    procedure Three_LastTwo()
    begin
        Walks(3, 'Doc=A Line=30');
        Rows('T,C,I,D,S,A,F,Doc+I', '1A30 2A30 | 2A30 1A30');
        Rows('I+C', '1A30 2A30 | 1A30 2A30');
        Observer.Verify();
    end;

    [Test]
    procedure Three_All()
    begin
        Walks(3, 'Kind=1 Doc=A Line=30');
        Rows('T,C,D,S', '1A30! first[1A30! 1A30] | desc 1A30! last[1A30 1A30!] | 1A30! last[1A30 1A30!]');
        Rows('I,A,Doc+I', '1A30! last[1A30 1A30!] | desc 1A30! first[1A30! 1A30] | 1A30! first[1A30! 1A30]');
        Rows('F', '1A30 | 1A30');
        Rows('I+C', '1A30! last[1A30 1A30!] | desc 1A30! first[1A30! 1A30] | 1A30! last[1A30 1A30!]');
        Observer.Verify();
    end;

    [Test]
    procedure Three_FirstAndRange()
    begin
        Walks(3, 'Kind=1 Doc=B..N');
        Rows('T,C,D,S', '1M10 1B10 1N10 1B30 1B20 1C10 | 1B20 1C10 1B30 1B10 1N10 1M10');
        Rows('I,A', '1B10 1N10 1M10 1B30 1B20 1C10 | 1B20 1C10 1B30 1M10 1B10 1N10');
        Rows('F', '1B10 1M10 1N10 1B20 1B30 1C10 | 1B20 1B30 1C10 1B10 1M10 1N10');
        Rows('Doc+I', '1B10 1B30 1B20 1C10 1M10 1N10 | 1B20 1B30 1B10 1C10 1M10 1N10');
        Rows('I+C', '1B10 1N10 1M10 1B30 1B20 1C10 | 1B10 1N10 1M10 1B30 1B20 1C10');
        Observer.Verify();
    end;

    [Test]
    procedure GetBySystemId_Next()
    begin
        Calls('Doc=A', 'BySystemId/A30 Next Next Back Back Set Next BySystemId/A60 Next BySystemId/B10 Next',
            'BySystemId/A30:1@A30=A1 Next:1@A50=A1 Next:1@A40=M1 Back:-1@A50=A1 Back:-1@A30=A1 Set:1@A20= Next:1@A60= BySystemId/A60:1@A60= Next:1@A30=A1 BySystemId/B10:1@B10=A1 Next:1@A40=M1',
            'BySystemId/A30:1@A30=-5 Next:1@A50=-5 Next:1@A20=0 Back:-1@A50=-5 Back:-1@A30=-5 Set:1@A30=-5 Next:1@A50=-5 BySystemId/A60:1@A60=0 Next:1@A40=3 BySystemId/B10:1@B10=-5 Next:1@A20=0');
    end;

    [Test]
    procedure GetBySystemId_Next_OneRow()
    begin
        Calls('Doc=N', 'BySystemId/N10 Next Back BySystemId/A60 Next',
            'BySystemId/N10:1@N10=A1 Next:0@N10=A1 Back:0@N10=A1 BySystemId/A60:1@A60= Next:1@N10=A1',
            'BySystemId/N10:1@N10=-5 Next:0@N10=-5 Back:0@N10=-5 BySystemId/A60:1@A60=0 Next:0@A60=0');
    end;

    [Test]
    procedure Modify_Next()
    begin
        Writes('Doc=A', 'Set Modify Next Modify Next Source/HIGH Next Next Back',
            'Set:1@A20= Modify:1@A20= Next:1@A60= Modify:1@A60= Next:1@A30=A1 Source/HIGH:1@A30=A1 Next:1@A50=A1 Next:1@A40=M1 Back:-1@A50=A1',
            ' A10HIGH0 A20NONE1 A30HIGH0 A40MID0 A50LOW0 A60ZERO1 B10LOW0 B20HIGH0 B30MID0 C10HIGH0 M10NONE0 N10LOW0',
            'Set:1@A30=-5 Modify:1@A30=-5 Next:1@A50=-5 Modify:1@A50=-5 Next:1@A20=0 Source/HIGH:1@A20=0 Next:1@A60=0 Next:1@A40=3 Back:-1@A60=0',
            ' A10HIGH0 A20HIGH0 A30LOW1 A40MID0 A50LOW1 A60ZERO0 B10LOW0 B20HIGH0 B30MID0 C10HIGH0 M10NONE0 N10LOW0');
    end;

    [Test]
    procedure Modify_Next_OneRow()
    begin
        Writes('Doc=N', 'Set Modify Next Back Source/HIGH Next First',
            'Set:1@N10=A1 Modify:1@N10=A1 Next:0@N10=A1 Back:0@N10=A1 Source/HIGH:1@N10=A1 Next:0@N10=A1 First:1@N10=Z9',
            ' A10HIGH0 A20NONE0 A30LOW0 A40MID0 A50LOW0 A60ZERO0 B10LOW0 B20HIGH0 B30MID0 C10HIGH0 M10NONE0 N10HIGH1',
            'Set:1@N10=-5 Modify:1@N10=-5 Next:0@N10=-5 Back:0@N10=-5 Source/HIGH:1@N10=-5 Next:0@N10=-5 First:1@N10=7',
            ' A10HIGH0 A20NONE0 A30LOW0 A40MID0 A50LOW0 A60ZERO0 B10LOW0 B20HIGH0 B30MID0 C10HIGH0 M10NONE0 N10HIGH1');
    end;

    [Test]
    procedure Filter_Removed()
    begin
        Calls('Doc=A', 'Set Next DocOff Next Next Back Back',
            'Set:1@A20= Next:1@A60= DocOff:@A60= Next:1@M10= Next:1@A30=A1 Back:-1@M10= Back:-1@A60=',
            'Set:1@A30=-5 Next:1@A50=-5 DocOff:@A50=-5 Next:1@B10=-5 Next:1@N10=-5 Back:-1@B10=-5 Back:-1@A50=-5');
    end;

    [Test]
    procedure Filter_Removed_OneRow()
    begin
        Calls('Doc=N', 'Set DocOff Next Back Back',
            'Set:1@N10=A1 DocOff:@N10=A1 Next:1@A40=M1 Back:-1@N10=A1 Back:-1@B10=A1',
            'Set:1@N10=-5 DocOff:@N10=-5 Next:1@A20=0 Back:-1@N10=-5 Back:-1@B10=-5');
    end;

    [Test]
    procedure Filter_Added()
    begin
        Calls('', 'Set Next On/Doc=A Next Next Back First',
            'Set:1@A20= Next:1@A60= On/Doc=A:@A60= Next:1@A30=A1 Next:1@A50=A1 Back:-1@A30=A1 First:1@A20=',
            'Set:1@A30=-5 Next:1@A50=-5 On/Doc=A:@A50=-5 Next:1@A20=0 Next:1@A60=0 Back:-1@A20=0 First:1@A30=-5');
    end;

    // A find of one key, then the filter on the last field goes: Next goes on from the blank lookup.
    [Test]
    procedure Filter_LastFieldRemoved()
    begin
        Calls('Doc=A Line=40', 'First LineOff Next Back',
            'First:1@A40= LineOff:@A40= Next:1@A60= Back:-1@A20=',
            'First:1@A40=0 LineOff:@A40=0 Next:1@A60=0 Back:-1@A20=0');
    end;

    [Test]
    procedure Count_Next()
    begin
        Calls('Doc=A', 'Count IsEmpty Set Count Next',
            'Count:6@0= IsEmpty:0@0= Set:1@A20= Count:6@A20= Next:1@A60=',
            'Count:6@0=0 IsEmpty:0@0=0 Set:1@A30=-5 Count:6@A30=-5 Next:1@A50=-5');
    end;

    [Test]
    procedure Copy_AutoCalc()
    begin
        Calls('Doc=A', 'Set Next Copy Next AutoCalc Next Set Next',
            'Set:1@A20= Next:1@A60= Copy:@A60= Next:1@A30=A1 AutoCalc:@A30=A1 Next:1@A50=A1 Set:1@A20= Next:1@A60=',
            'Set:1@A30=-5 Next:1@A50=-5 Copy:@A50=-5 Next:1@A20=0 AutoCalc:@A20=0 Next:1@A60=0 Set:1@A30=-5 Next:1@A50=-5');
    end;

    // The methods below run under a Code lookup key.
    local procedure CodeCalls(Filters: Text; CallNames: Text; CodeKey: Text; CodeLines: Text)
    begin
        Clear(Observer);
        Observer.Observe('C', Data.Methods('C', Filters, CallNames));
        Observer.Expect('C', CodeKey);
        if CodeLines <> '' then begin
            Observer.Observe('C lines', Data.Lines());
            Observer.Expect('C lines', CodeLines);
        end;
        Observer.Verify();
    end;

    [Test]
    procedure Get_Next()
    begin
        CodeCalls('Doc=A', 'Get/A30 Next Next Back Back Set Next Get/A60 Next Get/B10 Next',
            'Get/A30:1@A30=A1 Next:1@A50=A1 Next:1@A40=M1 Back:-1@A50=A1 Back:-1@A30=A1 Set:1@A20= Next:1@A60= Get/A60:1@A60= Next:1@A30=A1 Get/B10:1@B10=A1 Next:1@A40=M1', '');
    end;

    [Test]
    procedure Get_Next_OneRow()
    begin
        CodeCalls('Doc=N', 'Get/N10 Next Back Get/A60 Next',
            'Get/N10:1@N10=A1 Next:0@N10=A1 Back:0@N10=A1 Get/A60:1@A60= Next:1@N10=A1', '');
    end;

    [Test]
    procedure Find_Compare()
    begin
        CodeCalls('Doc=A', 'First = Next => > Next < Back - + Get/A40 = > <',
            'First:1@A20= =:1@A20= Next:1@A60= =>:1@A60= >:1@A30=A1 Next:1@A50=A1 <:1@A30=A1 Back:-1@A60= -:1@A20= +:1@A10=Z9 Get/A40:1@A40=M1 =:1@A40=M1 >:1@A10=Z9 <:1@A40=M1', '');
    end;

    [Test]
    procedure Find_Compare_OneRow()
    begin
        CodeCalls('Doc=N', 'First = => > < - +',
            'First:1@N10=A1 =:1@N10=A1 =>:1@N10=A1 >:0@N10=A1 <:0@N10=A1 -:1@N10=A1 +:1@N10=A1', '');
    end;

    [Test]
    procedure CalcSums_Next()
    begin
        CodeCalls('Doc=A', 'Count IsEmpty CalcSums Set Count CalcSums Next',
            'Count:6@0= IsEmpty:0@0= CalcSums:21@0= Set:1@A20= Count:6@A20= CalcSums:21@A20= Next:1@A60=', '');
    end;

    [Test]
    procedure Rename_Next()
    begin
        CodeCalls('Doc=A', 'Set Rename/A35 Next Rename/B15 Next Back',
            'Set:1@A20= Rename/A35:1@A35= Next:1@A60= Rename/B15:1@B15= Next:1@A30=A1 Back:-1@A35=',
            ' A10HIGH0 A30LOW0 A35NONE0 A40MID0 A50LOW0 B10LOW0 B15ZERO0 B20HIGH0 B30MID0 C10HIGH0 M10NONE0 N10LOW0');
    end;

    [Test]
    procedure Delete_Next()
    begin
        CodeCalls('Doc=A', 'Set Delete Next Next Delete Next Back',
            'Set:1@A20= Delete:1@A20= Next:1@A60= Next:1@A30=A1 Delete:1@A30=A1 Next:1@A50=A1 Back:-1@A60=',
            ' A10HIGH0 A40MID0 A50LOW0 A60ZERO0 B10LOW0 B20HIGH0 B30MID0 C10HIGH0 M10NONE0 N10LOW0');
    end;

    [Test]
    procedure ModifyAll_DeleteAll()
    begin
        CodeCalls('Doc=A', 'ModifyAll First DeleteAll Count IsEmpty',
            'ModifyAll:@0= First:1@A20= DeleteAll:@A20= Count:0@A20= IsEmpty:1@A20=',
            ' B10LOW0 B20HIGH0 B30MID0 C10HIGH0 M10NONE0 N10LOW0');
    end;

    // Reads from line A30 while the lookup source may not be read.
    [Test]
    procedure Denied_Document()
    var
        Which: Text;
        Expected: List of [Text];
        Place: Integer;
    begin
        Clear(Observer);
        Expected := '6@A30=A1,0@A30=A1,1@A20=,1@A20=,1@A10=Z9,1@A50=A1,-1@A60=,ERR DB:ClientReadDenied@A30=,ERR DB:ClientReadDenied@A30=,1@A50=A1,1@A60=,1@A20=,1@A10=Z9,ERR DB:ClientReadDenied@A30='.Split(',');
        foreach Which in 'Count,IsEmpty,Set,First,Last,Next,Back,=,=>,>,<,-,+,Get/A30'.Split(',') do begin
            Place += 1;
            Observer.Observe(Which, Data.Denied('C', 'Doc=A', Which));
            Observer.Expect(Which, Expected.Get(Place));
        end;
        Observer.Verify();
    end;
}
