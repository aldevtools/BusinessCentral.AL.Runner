// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-find-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); the objects of KeyLookupFlowFieldComposition.al, test codeunit 71607
// Probe (al-runner 10555): walks of keys that mix lookup and stored fields, Find('=>') and its siblings, a filter on the
//   primary key moved between two reads, writes with a Delete in their trigger, SetTable onto a record that has the key, and
//   reads while the lookup source may not be read.
// BC versions: measured on a local BC 28.5 only.
codeunit 71607 "REC KLC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "REC KLC Data";

    local procedure Walks(KeyName: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Data.Initialize();
        Observer.Observe('rec', Data.Walk(1, KeyName, 0));
        Observer.Observe('ref', Data.Walk(2, KeyName, 0));
        Observer.Expect('rec', Expected);
        Observer.Expect('ref', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure Walk_No_Code()
    begin
        Walks('No,Code', '7 8 2 3 1 4 5 6 9 10 / 10 9 6 5 4 1 3 2 8 7 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
    end;

    [Test]
    procedure Walk_Code_Stored()
    begin
        Walks('Code,Stored', '8 7 10 2 4 3 1 6 5 9 / 9 5 6 1 3 4 2 10 7 8 / [9 G2,,,0,,0,0] / 5 6 1 3 4 2 10 7 8');
    end;

    [Test]
    procedure Walk_Code_Second()
    begin
        Walks('Code,Second', '7 8 10 2 4 3 1 9 5 6 / 6 5 9 1 3 4 2 10 8 7 / [9 G2,A-1,,0,,0,0] 5 6 / 1 3 4 2 10 8 7');
    end;

    [Test]
    procedure Walk_Second_Code()
    begin
        Walks('Second,Code', '7 8 10 4 3 1 9 2 5 6 / 6 5 2 9 1 3 4 10 8 7 / [9 G2,A-1,,0,,0,0] 2 5 6 / 1 3 4 10 8 7');
    end;

    [Test]
    procedure Walk_No_Code_Time()
    begin
        Walks('No,Code,Time', '8 7 2 3 1 4 5 6 9 10 / 10 9 6 5 4 1 3 2 7 8 / [9 G2,,,5,2026-01-06,0,0] 10 / 6 5 4 1 3 2 7 8');
    end;

    [Test]
    procedure Walk_No_Stored_Code()
    begin
        Walks('No,Stored,Code', '8 7 2 1 3 4 6 5 9 10 / 10 9 5 6 4 3 1 2 7 8 / [9 G2,,,5,,0,0] 10 / 5 6 4 3 1 2 7 8');
    end;

    [Test]
    procedure Walk_No_Second_Stored_Code()
    begin
        Walks('No,Second,Stored,Code', '8 7 3 1 2 4 9 6 5 10 / 10 5 6 9 4 2 1 3 7 8 / [9 G2,A-1,,5,,0,0] 6 5 10 / 4 2 1 3 7 8');
    end;

    [Test]
    procedure Walk_Text_Second()
    begin
        Walks('Text,Second', '7 8 10 2 4 3 1 9 5 6 / 6 5 9 1 3 4 2 10 8 7 / [9 ,A-1,G2,0,,0,0] 5 6 / 1 3 4 2 10 8 7');
    end;

    [Test]
    procedure Walk_Flag_Amount_Text()
    begin
        Walks('Flag,Amount,Text', '8 7 2 3 1 4 5 6 9 10 / 10 9 6 5 4 1 3 2 7 8 / [9 ,,G2,0,,1,5.5] 10 / 6 5 4 1 3 2 7 8');
    end;

    [Test]
    procedure Walk_Stored_Time()
    begin
        Walks('Stored,Time', '2 4 6 10 8 1 5 9 7 3 / 3 7 9 5 1 8 10 6 4 2 / [9 ,,,0,2026-01-06,0,0] 7 3 / 5 1 8 10 6 4 2');
    end;

    [Test]
    procedure Walk_Directions()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Data.Initialize();
        Observer.Observe('no desc', Data.Walk(1, 'No,Code', 13));
        Observer.Observe('code desc', Data.Walk(1, 'No,Code', 10));
        Observer.Observe('all desc', Data.Walk(1, 'No,Code', -1));
        Observer.Expect('no desc', '10 4 5 6 9 2 3 1 7 8 / 8 7 1 3 2 9 6 5 4 10 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
        Observer.Expect('code desc', '7 8 1 3 2 5 6 9 4 10 / 10 4 9 6 5 2 3 1 8 7 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
        Observer.Expect('all desc', '10 9 6 5 4 1 3 2 8 7 / 7 8 2 3 1 4 5 6 9 10 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
        Observer.Verify();
    end;

    local procedure Finds(Carrier: Integer; KeyName: Text; Which: Text; NoFilter: Text; Inside: Text; Blank: Text; Outside: Text; Changed: Text; ChangedInside: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('none', Data.FindFrom(Carrier, KeyName, Which, 5, '-', ''));
        Observer.Observe('inside', Data.FindFrom(Carrier, KeyName, Which, 5, 'G2', ''));
        Observer.Observe('blank', Data.FindFrom(Carrier, KeyName, Which, 7, '', ''));
        Observer.Observe('outside', Data.FindFrom(Carrier, KeyName, Which, 1, 'G2', ''));
        Observer.Observe('changed', Data.FindFrom(Carrier, KeyName, Which, 5, '-', 'A1'));
        Observer.Observe('changed inside', Data.FindFrom(Carrier, KeyName, Which, 5, 'G2', 'A1'));
        Observer.Expect('none', NoFilter);
        Observer.Expect('inside', Inside);
        Observer.Expect('blank', Blank);
        Observer.Expect('outside', Outside);
        Observer.Expect('changed', Changed);
        Observer.Expect('changed inside', ChangedInside);
        Observer.Verify();
    end;

    [Test]
    procedure Find_Rec_EqualGreater()
    begin
        Finds(1, 'Code', '=>', '1 5 G2 0: 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9', '1 6 G2 0: 9', '1 6 G2 0: 9');
    end;

    [Test]
    procedure Find_Ref_Code_EqualGreater()
    begin
        Finds(2, 'Code', '=>', '1 7  0: 8 10 2 4 3 1 5 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9',
            '1 7  0: 8 10 2 4 5 3 1 6 9', '1 6 G2 0: 9');
    end;

    [Test]
    procedure Find_Ref_Code_EqualLess()
    begin
        Finds(2, 'Code', '=<', '0 5  0: 7 8 10 2 4 3 1 5 6 9', '0 5  0: 5 6 9', '1 7  0: 8', '0 1  0: 5 6 9',
            '0 5  0: 7 8 10 2 4 5 3 1 6 9', '0 5  0: 6 9');
    end;

    [Test]
    procedure Find_Ref_Code_All()
    begin
        Finds(2, 'Code', '=><', '1 7  0: 8 10 2 4 3 1 5 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9',
            '1 7  0: 8 10 2 4 5 3 1 6 9', '1 6 G2 0: 9');
    end;

    [Test]
    procedure Find_Ref_No_EqualGreater()
    begin
        Finds(2, 'No', '=>', '1 7  0: 8 1 2 3 4 5 6 9 10', '1 5  5: 6 9', '1 7  0: 8', '1 5  5: 6 9',
            '1 7  0: 8 1 2 3 4 5 6 9 10', '1 6  5: 9');
    end;

    [Test]
    procedure Find_Ref_No_EqualLess()
    begin
        Finds(2, 'No', '=<', '0 5  0: 7 8 1 2 3 4 5 6 9 10', '0 5  0: 5 6 9', '1 7  0: 8', '0 1  0: 5 6 9',
            '0 5  0: 7 8 1 2 3 4 5 6 9 10', '0 5  0: 6 9');
    end;

    [Test]
    procedure Find_GetTable_Code_EqualGreater()
    begin
        Finds(3, 'Code', '=>', '1 7  0: 8 10 2 4 3 1 5 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9',
            '1 7  0: 8 10 2 4 5 3 1 6 9', '1 6 G2 0: 9');
    end;

    local procedure Moves(KeyName: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Data.Initialize();
        Observer.Observe('1>2', Data.Moved(KeyName, 1, '2'));
        Observer.Observe('2>1', Data.Moved(KeyName, 2, '1'));
        Observer.Observe('1>3', Data.Moved(KeyName, 1, '3'));
        Observer.Observe('2>3', Data.Moved(KeyName, 2, '3'));
        Observer.Observe('4>3', Data.Moved(KeyName, 4, '3'));
        Observer.Observe('3>4', Data.Moved(KeyName, 3, '4'));
        Observer.Observe('4>2', Data.Moved(KeyName, 4, '2'));
        Observer.Observe('1>234', Data.Moved(KeyName, 1, '2|3|4'));
        Observer.Observe('3>1245', Data.Moved(KeyName, 3, '1|2|4|5'));
        Observer.Expect('1>2', '1:2 0:1 ');
        Observer.Expect('2>1', '1:1 0:2 ');
        Observer.Expect('1>3', '1:3 0:1 ');
        Observer.Expect('2>3', '1:3 0:2 ');
        Observer.Expect('4>3', '1:3 0:4 ');
        Observer.Expect('3>4', '1:4 0:3 ');
        Observer.Expect('4>2', '1:2 0:4 ');
        Observer.Expect('1>234', '1:2 0:1 ');
        Observer.Expect('3>1245', '1:2 0:3 ');
        Observer.Verify();
    end;

    [Test]
    procedure Moved_Text()
    begin
        Moves('Text');
    end;

    [Test]
    procedure Moved_Code()
    begin
        Moves('Code');
    end;

    local procedure Writes(KeyName: Text; Method: Text; NoDelete: Text; Deleted: Text; DeletedRunTrigger: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('none', Data.Write(KeyName, Method, 0));
        Observer.Observe('Delete()', Data.Write(KeyName, Method, 1));
        Observer.Observe('Delete(false)', Data.Write(KeyName, Method, 2));
        Observer.Observe('Delete(true)', Data.Write(KeyName, Method, 3));
        Observer.Expect('none', NoDelete);
        Observer.Expect('Delete()', Deleted);
        Observer.Expect('Delete(false)', Deleted);
        Observer.Expect('Delete(true)', DeletedRunTrigger);
        Observer.Verify();
    end;

    [Test]
    procedure Write_Code_Validate()
    begin
        Writes('Code', 'Validate', '4 4 stored=9 rows=1  next 3 1 5 6 9',
            '4 4 stored=9 rows=0 event 0 4 Group Code;deleted 1; next 3 1 5 6 9',
            '4 4 stored=9 rows=0 OnDelete 4 Group Code;event 1 4 Group Code;deleted 1; next 3 1 5 6 9');
    end;

    [Test]
    procedure Write_Code_Modify()
    var
        Gone: Text;
    begin
        Gone := 'The REC KLC Line does not exist. Identification fields and values: Id=''4''';
        Writes('Code', 'Modify', '4 4 stored=9 rows=1  next 3 1 5 6 9', Gone, Gone);
    end;

    [Test]
    procedure Write_Time_Validate()
    begin
        Writes('Time', 'Validate', '3 3 stored=9 rows=1  next 4 5 6 9 10',
            '3 3 stored=9 rows=0 event 0 3 Group Time;deleted 1; next 4 5 6 9 10',
            '3 3 stored=9 rows=0 OnDelete 3 Group Time;event 1 3 Group Time;deleted 1; next 4 5 6 9 10');
    end;

    [Test]
    procedure Write_Time_Modify()
    var
        Gone: Text;
    begin
        Gone := 'The REC KLC Line does not exist. Identification fields and values: Id=''3''';
        Writes('Time', 'Modify', '3 3 stored=9 rows=1  next 4 5 6 9 10', Gone, Gone);
    end;

    local procedure Replaces(Source: Text; Deleted: Text; Modified: Text; Inserted: Text; Validated: Text)
    var
        Observer: Codeunit "Probe Observer";
        Marked: Integer;
        Action: Text;
    begin
        foreach Action in 'Delete,Modify,Insert,Validate'.Split(',') do
            for Marked := 0 to 2 do begin
                Observer.Observe(Action + Format(Marked), Data.Replace(Marked, Source, Action));
                case Action of
                    'Delete':
                        Observer.Expect(Action + Format(Marked), Deleted);
                    'Modify':
                        Observer.Expect(Action + Format(Marked), Modified);
                    'Insert':
                        Observer.Expect(Action + Format(Marked), Inserted);
                    'Validate':
                        Observer.Expect(Action + Format(Marked), Validated);
                end;
            end;
        Observer.Verify();
    end;

    [Test]
    procedure Replace_PrimaryKey()
    begin
        Replaces('PK', 'Id 4  1 OnDelete 4 Id;event 1 4 Id; rows=9 next 5 6 7 8 9 10', 'Id 4  1 rows=10 next 5 6 7 8 9 10',
            'Id 4  1 rows=11 next', 'Id 4   rows=10 next 5 6 7 8 9 10');
    end;

    [Test]
    procedure Replace_View()
    begin
        Replaces('View', 'Group Code 2 A_1 1 OnDelete 2 Group Code;event 1 2 Group Code; rows=9 next 4 3 1 5 6 9',
            'Group Code 2 A_1 1 rows=10 next 4 3 1 5 6 9', 'Group Code 2 A_1 1 rows=11 next 4 3 1 5 6 9',
            'Group Code 2 A_1  rows=10 next 4 3 1 5 6 9');
    end;

    [Test]
    procedure Replace_GetTable()
    begin
        Replaces('GetTable', 'Group Code 2 A_1 1 OnDelete 2 Group Code;event 1 2 Group Code; rows=9 next 4 3 1 5 6 9',
            'Group Code 2 A_1 1 rows=10 next 4 3 1 5 6 9', 'Group Code 2 A_1 1 rows=11 next 4 3 1 5 6 9',
            'Group Code 2 A_1  rows=10 next 4 3 1 5 6 9');
    end;

    local procedure DeniedAll(FilterOn: Text; FromRow: Integer; Counted: Text; Empty: Text; FindSetRow: Text; FindLastRow: Text; NextRow: Text; Equal: Text; EqualGreater: Text; Greater: Text; Less: Text; First: Text)
    var
        Observer: Codeunit "Probe Observer";
        Which: Text;
    begin
        foreach Which in 'Count,IsEmpty,FindSet,FindLast,Next,=,=>,>,<,-'.Split(',') do
            Observer.Observe(Which, Data.Denied(Which, FilterOn, FromRow));
        Observer.Expect('Count', Counted);
        Observer.Expect('IsEmpty', Empty);
        Observer.Expect('FindSet', FindSetRow);
        Observer.Expect('FindLast', FindLastRow);
        Observer.Expect('Next', NextRow);
        Observer.Expect('=', Equal);
        Observer.Expect('=>', EqualGreater);
        Observer.Expect('>', Greater);
        Observer.Expect('<', Less);
        Observer.Expect('-', First);
        Observer.Verify();
    end;

    [Test]
    procedure Denied_NoFilter()
    var
        Denied: Text;
    begin
        Denied := 'ERR DB:ClientReadDenied 5  0';
        DeniedAll('-', 5, '10 5 G2 0', '0 5 G2 0', '1 7  0', '1 9 G2 0', '1 6 G2 0', Denied, Denied, '1 6 G2 0', '1 1 AB 0',
            '1 7  0');
    end;

    [Test]
    procedure Denied_KeyFilter_Inside()
    var
        Denied: Text;
    begin
        Denied := 'ERR DB:ClientReadDenied 5  0';
        DeniedAll('Code', 5, '3 5 G2 0', '0 5 G2 0', '1 5 G2 0', '1 9 G2 0', '1 6 G2 0', Denied, Denied, '1 6 G2 0', '0 5 G2 0',
            '1 5 G2 0');
    end;

    [Test]
    procedure Denied_KeyFilter_Outside()
    begin
        DeniedAll('Code', 1, '3 1 AB 0', '0 1 AB 0', '1 5 G2 0', '1 9 G2 0', '1 5 G2 0', '0 1 AB 0', '1 5 G2 0', '1 5 G2 0',
            '0 1 AB 0', '1 5 G2 0');
    end;

    [Test]
    procedure Denied_OtherFilter()
    var
        Denied: Text;
    begin
        Denied := 'ERR DB:ClientReadDenied 5  0';
        DeniedAll('No', 5, '4 5 G2 0', '0 5 G2 0', '1 4 A1 0', '1 9 G2 0', '1 6 G2 0', Denied, Denied, '1 6 G2 0', '1 4 A1 0',
            '1 4 A1 0');
    end;
}
